import { Injectable, NotFoundException, Logger } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import { Inject } from '@nestjs/common';
import { Cache } from 'cache-manager';
import { RekognitionClient, DetectCustomLabelsCommand } from '@aws-sdk/client-rekognition';
import { TranslateClient, TranslateTextCommand } from '@aws-sdk/client-translate';
import { SQSClient, SendMessageCommand } from '@aws-sdk/client-sqs';
import { ConfigService } from '@nestjs/config';
import { IsString, IsUUID, IsOptional, IsEnum, IsBoolean } from 'class-validator';
import { Transform, Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Exhibit, ExhibitContent, ExhibitCategory } from './exhibit.entity';

export class ExhibitQueryDto {
  @ApiPropertyOptional() @IsOptional() @IsUUID()   galleryId?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() lang?:      string;
  @ApiPropertyOptional() @IsOptional() @IsEnum(ExhibitCategory) category?: ExhibitCategory;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() @Transform(({ value }) => value === 'true') featured?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsString() search?:    string;
  @ApiPropertyOptional() @IsOptional() @Type(() => Number) page?:  number;
  @ApiPropertyOptional() @IsOptional() @Type(() => Number) limit?: number;
}

export class RecognizeExhibitDto {
  @ApiProperty() @IsString() imageBase64: string;
  @ApiProperty() @IsUUID()   museumId:    string;
}

export class RecognitionResultDto {
  exhibitId:    string | null;
  confidence:   number;
  source:       string;
  processingMs: number;
}

@Injectable()
export class ExhibitsService {
  private readonly logger      = new Logger(ExhibitsService.name);
  private readonly rekognition: RekognitionClient;
  private readonly translate:   TranslateClient;
  private readonly sqs:         SQSClient;

  constructor(
    @InjectRepository(Exhibit)        private readonly exhibitRepo: Repository<Exhibit>,
    @InjectRepository(ExhibitContent) private readonly contentRepo: Repository<ExhibitContent>,
    @Inject(CACHE_MANAGER)            private readonly cache:       Cache,
    private readonly config:          ConfigService,
  ) {
    const region = config.get('AWS_REGION', 'us-east-1');
    this.rekognition = new RekognitionClient({ region });
    this.translate   = new TranslateClient({ region });
    this.sqs         = new SQSClient({ region });
  }

  async findAll(museumId: string, query: ExhibitQueryDto) {
    const page  = query.page  ?? 1;
    const limit = query.limit ?? 20;
    const cacheKey = `exhibits:${museumId}:${JSON.stringify(query)}`;
    const cached   = await this.cache.get(cacheKey);
    if (cached) return cached;

    const qb = this.exhibitRepo.createQueryBuilder('e')
      .where('e.museum_id = :museumId AND e.is_published = true', { museumId })
      .leftJoinAndSelect('e.contents', 'c', 'c.language_code = :lang', { lang: query.lang ?? 'en' })
      .orderBy('e.sort_order', 'ASC')
      .addOrderBy('e.view_count', 'DESC');

    if (query.galleryId) qb.andWhere('e.gallery_id = :galleryId', { galleryId: query.galleryId });
    if (query.category)  qb.andWhere('e.category = :category',   { category:  query.category });
    if (query.featured)  qb.andWhere('e.is_featured = true');
    if (query.search)    qb.andWhere('e.name ILIKE :search',     { search: `%${query.search}%` });

    const [items, total] = await qb.skip((page - 1) * limit).take(limit).getManyAndCount();
    const enriched = items.map((e) => ({
      ...e,
      localizedContent: e.contents?.[0] ?? null,
    }));
    const result = { items: enriched, total, page, limit };
    await this.cache.set(cacheKey, result, 300);
    return result;
  }

  async findOne(id: string, museumId: string, lang = 'en') {
    const cacheKey = `exhibit:${id}:${lang}`;
    const cached   = await this.cache.get(cacheKey);
    if (cached) return cached;

    const exhibit = await this.exhibitRepo.findOne({
      where: { id, museumId, isPublished: true },
      relations: ['contents'],
    });
    if (!exhibit) throw new NotFoundException(`Exhibit ${id} not found`);

    this.exhibitRepo.increment({ id }, 'viewCount', 1).catch(() => {});
    const content = exhibit.contents?.find((c) => c.languageCode === lang)
      ?? exhibit.contents?.find((c) => c.languageCode === 'en')
      ?? null;
    const result = { ...exhibit, localizedContent: content };
    await this.cache.set(cacheKey, result, 300);
    return result;
  }

  async recognize(dto: RecognizeExhibitDto): Promise<RecognitionResultDto> {
    const startTime = Date.now();
    const cacheKey  = `recog:${dto.museumId}:${dto.imageBase64.slice(0, 60)}`;
    const cached    = await this.cache.get<RecognitionResultDto>(cacheKey);
    if (cached) return { ...cached, source: 'cache', processingMs: Date.now() - startTime };

    try {
      const projectArn = this.config.get<string>('REKOGNITION_PROJECT_ARN');
      if (!projectArn) {
        return { exhibitId: null, confidence: 0, source: 'not_configured', processingMs: Date.now() - startTime };
      }
      const cmd = new DetectCustomLabelsCommand({
        ProjectVersionArn: projectArn,
        Image:             { Bytes: Buffer.from(dto.imageBase64, 'base64') },
        MinConfidence:     70,
        MaxResults:        3,
      });
      const res    = await this.rekognition.send(cmd);
      const labels = res.CustomLabels ?? [];
      if (labels.length > 0) {
        const top    = labels[0];
        const result: RecognitionResultDto = {
          exhibitId:    top.Name!,
          confidence:   top.Confidence! / 100,
          source:       'rekognition',
          processingMs: Date.now() - startTime,
        };
        await this.cache.set(cacheKey, result, 30);
        this.logRecognitionEvent(dto.museumId, top.Name!, top.Confidence!);
        return result;
      }
    } catch (err) {
      this.logger.error('Rekognition error', { error: (err as Error).message });
    }
    return { exhibitId: null, confidence: 0, source: 'not_found', processingMs: Date.now() - startTime };
  }

  private async logRecognitionEvent(museumId: string, exhibitId: string, confidence: number) {
    const url = this.config.get<string>('SQS_INTERACTIONS_URL');
    if (!url) return;
    try {
      await this.sqs.send(new SendMessageCommand({
        QueueUrl:    url,
        MessageBody: JSON.stringify({ type: 'exhibit_recognized', museumId, exhibitId, confidence, timestamp: new Date().toISOString() }),
      }));
    } catch (_) {}
  }
}
