import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import { Inject } from '@nestjs/common';
import { Cache } from 'cache-manager';
import { IsString, IsOptional, IsBoolean, IsEnum, IsArray } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Exhibit, ExhibitCategory } from '../exhibits/exhibit.entity';
import { ExhibitContent } from '../exhibits/exhibit.entity';

export class CreateExhibitDto {
  @ApiProperty()  @IsString()                           name:      string;
  @ApiProperty()  @IsString()                           galleryId: string;
  @ApiPropertyOptional() @IsOptional() @IsString()      era?:      string;
  @ApiPropertyOptional() @IsOptional() @IsEnum(ExhibitCategory) category?: ExhibitCategory;
  @ApiPropertyOptional() @IsOptional() @IsArray()       tags?:     string[];
}

export class UpdateExhibitDto {
  @ApiPropertyOptional() @IsOptional() @IsString()  name?:      string;
  @ApiPropertyOptional() @IsOptional() @IsString()  era?:       string;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() isPublished?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() isFeatured?:  boolean;
  @ApiPropertyOptional() @IsOptional() @IsArray()   tags?:       string[];
  @ApiPropertyOptional() @IsOptional()              geolocation?: Record<string, number>;
  @ApiPropertyOptional() @IsOptional()              quizData?:   Record<string, unknown>;
}

export class UpsertContentDto {
  @ApiProperty() @IsString() languageCode:  string;
  @ApiProperty() @IsString() title:         string;
  @ApiProperty() @IsString() description:   string;
  @ApiPropertyOptional() @IsOptional() @IsString() audioUrl?:        string;
  @ApiPropertyOptional() @IsOptional() @IsString() transcript?:      string;
  @ApiPropertyOptional() @IsOptional() @IsString() signLanguageUrl?: string;
}

@Injectable()
export class CmsService {
  private readonly logger = new Logger(CmsService.name);

  constructor(
    @InjectRepository(Exhibit)        private readonly exhibitRepo: Repository<Exhibit>,
    @InjectRepository(ExhibitContent) private readonly contentRepo: Repository<ExhibitContent>,
    @Inject(CACHE_MANAGER)            private readonly cache: Cache,
  ) {}

  async createExhibit(museumId: string, dto: CreateExhibitDto) {
    const exhibit = this.exhibitRepo.create({ museumId, ...dto });
    return this.exhibitRepo.save(exhibit);
  }

  async updateExhibit(id: string, museumId: string, dto: UpdateExhibitDto) {
    const exhibit = await this.exhibitRepo.findOne({ where: { id, museumId } });
    if (!exhibit) throw new NotFoundException(`Exhibit ${id} not found`);
    Object.assign(exhibit, dto);
    if (dto.isPublished && !exhibit.publishedAt) exhibit.publishedAt = new Date();
    const saved = await this.exhibitRepo.save(exhibit);
    await this.cache.del(`exhibit:${id}:en`);
    return saved;
  }

  async deleteExhibit(id: string, museumId: string) {
    const exhibit = await this.exhibitRepo.findOne({ where: { id, museumId } });
    if (!exhibit) throw new NotFoundException(`Exhibit ${id} not found`);
    await this.exhibitRepo.delete(id);
    await this.cache.del(`exhibit:${id}:en`);
    return { deleted: true, id };
  }

  async upsertContent(exhibitId: string, dto: UpsertContentDto) {
    const existing = await this.contentRepo.findOne({
      where: { exhibitId, languageCode: dto.languageCode },
    });
    if (existing) {
      Object.assign(existing, dto);
      const saved = await this.contentRepo.save(existing);
      await this.cache.del(`exhibit:${exhibitId}:${dto.languageCode}`);
      return saved;
    }
    const content = this.contentRepo.create({ exhibitId, ...dto });
    return this.contentRepo.save(content);
  }

  async listExhibits(museumId: string, page = 1, limit = 50) {
    const [items, total] = await this.exhibitRepo.findAndCount({
      where: { museumId },
      order: { createdAt: 'DESC' },
      skip:  (page - 1) * limit,
      take:  limit,
    });
    return { items, total, page, limit };
  }
}
