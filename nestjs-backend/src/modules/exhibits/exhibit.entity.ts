import {
  Entity, PrimaryGeneratedColumn, Column, CreateDateColumn,
  UpdateDateColumn, ManyToOne, OneToMany, JoinColumn, Index,
} from 'typeorm';

export enum ExhibitCategory {
  ARTIFACT     = 'artifact',
  PAINTING     = 'painting',
  SCULPTURE    = 'sculpture',
  FOSSIL       = 'fossil',
  MANUSCRIPT   = 'manuscript',
  INSTALLATION = 'installation',
  DIGITAL      = 'digital',
}

@Entity('exhibit_content')
@Index(['exhibitId', 'languageCode'], { unique: true })
export class ExhibitContent {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'exhibit_id', type: 'uuid' }) exhibitId: string;
  @Column({ name: 'language_code', length: 5 }) languageCode: string;
  @Column({ length: 255 }) title: string;
  @Column({ type: 'text' }) description: string;
  @Column({ name: 'audio_url',         nullable: true }) audioUrl: string;
  @Column({ type: 'text',              nullable: true }) transcript: string;
  @Column({ name: 'sign_language_url', nullable: true }) signLanguageUrl: string;
}

@Entity('exhibits')
@Index(['galleryId', 'isPublished'])
@Index(['museumId'])
export class Exhibit {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'gallery_id', type: 'uuid' }) galleryId: string;
  @Column({ name: 'museum_id',  type: 'uuid' }) museumId:  string;
  @Column({ length: 255 }) name: string;
  @Column({ length: 100, nullable: true }) era: string;
  @Column({ type: 'enum', enum: ExhibitCategory, default: ExhibitCategory.ARTIFACT }) category: ExhibitCategory;
  @Column({ name: 'recognition_model_key', nullable: true }) recognitionModelKey: string;
  @Column({ type: 'jsonb', nullable: true }) geolocation: { x: number; y: number; floor: number };
  @Column({ name: 'is_published', default: false }) isPublished: boolean;
  @Column({ name: 'is_featured',  default: false }) isFeatured: boolean;
  @Column({ name: 'sort_order',   default: 0 }) sortOrder: number;
  @Column({ name: 'quiz_data', type: 'jsonb', nullable: true }) quizData: Record<string, unknown>;
  @Column({ type: 'simple-array', nullable: true }) tags: string[];
  @Column({ name: 'view_count', default: 0 }) viewCount: number;
  @Column({ type: 'decimal', precision: 3, scale: 2, name: 'avg_rating', nullable: true }) avgRating: number;
  @Column({ name: 'published_at', type: 'timestamptz', nullable: true }) publishedAt: Date;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
  @UpdateDateColumn({ name: 'updated_at' }) updatedAt: Date;

  @OneToMany('ArAsset', 'exhibit')  arAssets: any[];
  @OneToMany(() => ExhibitContent, (c) => c.exhibitId) contents: ExhibitContent[];
}
