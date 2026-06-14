import {
  Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, Index,
} from 'typeorm';

export enum ArAssetType {
  MODEL_PRIMARY        = 'model_primary',
  MODEL_LOD_1          = 'model_lod_1',
  MODEL_LOD_2          = 'model_lod_2',
  AUDIO_NARRATION      = 'audio_narration',
  AUDIO_AMBIENCE       = 'audio_ambience',
  VIDEO_RECONSTRUCTION = 'video_reconstruction',
  IMAGE_REFERENCE      = 'image_reference',
  SIGN_LANGUAGE        = 'sign_language_video',
  ANIMATION            = 'animation_sequence',
}

export enum AssetFormat {
  GLTF = 'gltf', GLB = 'glb', USDZ = 'usdz',
  MP3  = 'mp3',  MP4 = 'mp4', WEBM = 'webm',
  JPG  = 'jpg',  PNG = 'png', WEBP = 'webp',
}

@Entity('ar_assets')
@Index(['exhibitId', 'assetType'])
export class ArAsset {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'exhibit_id', type: 'uuid' }) exhibitId: string;
  @Column({ name: 'asset_type', type: 'enum', enum: ArAssetType }) assetType: ArAssetType;
  @Column({ name: 's3_key',  length: 512 }) s3Key:   string;
  @Column({ name: 'cdn_url', length: 512, nullable: true }) cdnUrl: string;
  @Column({ name: 'file_size', type: 'bigint', nullable: true }) fileSize: number;
  @Column({ type: 'enum', enum: AssetFormat, nullable: true }) format: AssetFormat;
  @Column({ name: 'duration_sec', nullable: true }) durationSec: number;
  @Column({ type: 'jsonb', nullable: true }) metadata: Record<string, unknown>;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
}
