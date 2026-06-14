import { Injectable, Logger, NotFoundException, BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import { Inject } from '@nestjs/common';
import { Cache } from 'cache-manager';
import { IsEnum, IsUUID, IsNumber, IsOptional, IsString } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  S3Client, PutObjectCommand, DeleteObjectCommand, HeadObjectCommand,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { CloudFrontClient, CreateInvalidationCommand } from '@aws-sdk/client-cloudfront';
import { ArAsset, ArAssetType, AssetFormat } from './ar-asset.entity';
import { randomUUID } from 'crypto';

export class GetPresignedUploadUrlDto {
  @ApiProperty() @IsUUID()               exhibitId:    string;
  @ApiProperty() @IsEnum(ArAssetType)    assetType:    ArAssetType;
  @ApiProperty() @IsEnum(AssetFormat)    format:       AssetFormat;
  @ApiProperty() @IsNumber()             fileSizeBytes: number;
  @ApiPropertyOptional() @IsOptional() @IsString() contentType?: string;
}

export class ConfirmAssetUploadDto {
  @ApiProperty() @IsUUID()               exhibitId: string;
  @ApiProperty() @IsString()             s3Key:     string;
  @ApiProperty() @IsEnum(ArAssetType)    assetType: ArAssetType;
  @ApiProperty() @IsEnum(AssetFormat)    format:    AssetFormat;
  @ApiPropertyOptional() @IsOptional()   metadata?: Record<string, unknown>;
}

const MAX_SIZES: Record<string, number> = {
  [ArAssetType.MODEL_PRIMARY]:          100 * 1024 * 1024,
  [ArAssetType.MODEL_LOD_1]:             30 * 1024 * 1024,
  [ArAssetType.MODEL_LOD_2]:             10 * 1024 * 1024,
  [ArAssetType.AUDIO_NARRATION]:         50 * 1024 * 1024,
  [ArAssetType.AUDIO_AMBIENCE]:          50 * 1024 * 1024,
  [ArAssetType.VIDEO_RECONSTRUCTION]:   500 * 1024 * 1024,
  [ArAssetType.IMAGE_REFERENCE]:         20 * 1024 * 1024,
  [ArAssetType.SIGN_LANGUAGE]:          200 * 1024 * 1024,
  [ArAssetType.ANIMATION]:               50 * 1024 * 1024,
};

const CONTENT_TYPES: Record<string, string> = {
  [AssetFormat.GLTF]: 'model/gltf+json',
  [AssetFormat.GLB]:  'model/gltf-binary',
  [AssetFormat.USDZ]: 'model/vnd.usdz+zip',
  [AssetFormat.MP3]:  'audio/mpeg',
  [AssetFormat.MP4]:  'video/mp4',
  [AssetFormat.WEBM]: 'video/webm',
  [AssetFormat.JPG]:  'image/jpeg',
  [AssetFormat.PNG]:  'image/png',
  [AssetFormat.WEBP]: 'image/webp',
};

@Injectable()
export class ArAssetsService {
  private readonly logger    = new Logger(ArAssetsService.name);
  private readonly s3:         S3Client;
  private readonly cloudfront: CloudFrontClient;
  private readonly bucket:     string;
  private readonly cdnUrl:     string;
  private readonly cfDistId:   string;

  constructor(
    @InjectRepository(ArAsset) private readonly assetRepo: Repository<ArAsset>,
    private readonly config: ConfigService,
    @Inject(CACHE_MANAGER) private readonly cache: Cache,
  ) {
    const region  = config.get('AWS_REGION', 'us-east-1');
    this.s3         = new S3Client({ region });
    this.cloudfront = new CloudFrontClient({ region: 'us-east-1' });
    this.bucket     = config.get<string>('S3_BUCKET', '');
    this.cdnUrl     = config.get<string>('CDN_URL',   '');
    this.cfDistId   = config.get<string>('CLOUDFRONT_DISTRIBUTION_ID', '');
  }

  async getPresignedUploadUrl(museumId: string, dto: GetPresignedUploadUrlDto) {
    const maxSize = MAX_SIZES[dto.assetType] ?? 100 * 1024 * 1024;
    if (dto.fileSizeBytes > maxSize)
      throw new BadRequestException(`File exceeds ${maxSize} bytes for type ${dto.assetType}`);

    const ext    = dto.format.toLowerCase();
    const s3Key  = `museums/${museumId}/exhibits/${dto.exhibitId}/${dto.assetType}/${randomUUID()}.${ext}`;
    const cmd    = new PutObjectCommand({
      Bucket:        this.bucket,
      Key:           s3Key,
      ContentType:   dto.contentType ?? CONTENT_TYPES[dto.format] ?? 'application/octet-stream',
      ContentLength: dto.fileSizeBytes,
    });
    const uploadUrl = await getSignedUrl(this.s3, cmd, { expiresIn: 3600 });
    return { uploadUrl, s3Key, expiresIn: 3600 };
  }

  async confirmUpload(dto: ConfirmAssetUploadDto): Promise<ArAsset> {
    try {
      const head    = await this.s3.send(new HeadObjectCommand({ Bucket: this.bucket, Key: dto.s3Key }));
      const cdnUrl  = `${this.cdnUrl}/${dto.s3Key}`;
      const existing = await this.assetRepo.findOne({ where: { exhibitId: dto.exhibitId, assetType: dto.assetType } });
      if (existing) {
        await this.s3.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: existing.s3Key })).catch(() => {});
        await this.invalidateCache([`/${existing.s3Key}`]);
        await this.assetRepo.update(existing.id, { s3Key: dto.s3Key, cdnUrl, fileSize: head.ContentLength, format: dto.format, metadata: dto.metadata });
        await this.cache.del(`exhibit-assets:${dto.exhibitId}`);
        return this.assetRepo.findOne({ where: { id: existing.id } });
      }
      const asset = this.assetRepo.create({ exhibitId: dto.exhibitId, assetType: dto.assetType, s3Key: dto.s3Key, cdnUrl, fileSize: head.ContentLength, format: dto.format, metadata: dto.metadata });
      const saved  = await this.assetRepo.save(asset);
      await this.cache.del(`exhibit-assets:${dto.exhibitId}`);
      return saved;
    } catch (err) {
      if (err.name === 'NoSuchKey' || err.name === 'NotFound')
        throw new BadRequestException(`S3 object not found at: ${dto.s3Key}`);
      throw err;
    }
  }

  async getExhibitAssetUrls(exhibitId: string, platform?: string) {
    const cacheKey = `exhibit-assets:${exhibitId}:${platform ?? 'all'}`;
    const cached   = await this.cache.get(cacheKey);
    if (cached) return cached;
    const assets   = await this.assetRepo.find({ where: { exhibitId } });
    const result   = { exhibitId, platform: platform ?? 'all', assets, totalAssets: assets.length };
    await this.cache.set(cacheKey, result, 300);
    return result;
  }

  async deleteAsset(assetId: string) {
    const asset = await this.assetRepo.findOne({ where: { id: assetId } });
    if (!asset) throw new NotFoundException(`Asset ${assetId} not found`);
    await this.s3.send(new DeleteObjectCommand({ Bucket: this.bucket, Key: asset.s3Key })).catch(() => {});
    await this.invalidateCache([`/${asset.s3Key}`]);
    await this.assetRepo.delete(assetId);
    await this.cache.del(`exhibit-assets:${asset.exhibitId}`);
    return { deleted: true, assetId };
  }

  private async invalidateCache(paths: string[]) {
    if (!this.cfDistId) return;
    try {
      await this.cloudfront.send(new CreateInvalidationCommand({
        DistributionId:    this.cfDistId,
        InvalidationBatch: { Paths: { Quantity: paths.length, Items: paths }, CallerReference: `inv-${Date.now()}` },
      }));
    } catch (err) {
      this.logger.error('CloudFront invalidation failed', err);
    }
  }
}
