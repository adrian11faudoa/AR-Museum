import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, UpdateDateColumn, Index,
} from 'typeorm';

@Entity('tours')
@Index(['museumId', 'isPublished'])
export class Tour {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'museum_id', type: 'uuid' }) museumId: string;
  @Column({ length: 255 }) name: string;
  @Column({ name: 'is_self_guided', default: true }) isSelfGuided: boolean;
  @Column({ name: 'exhibit_sequence', type: 'jsonb', default: [] })
  exhibitSequence: Array<{ exhibitId: string; note?: string; durationMin?: number }>;
  @Column({ name: 'estimated_duration_min', nullable: true }) estimatedDurationMin: number;
  @Column({ name: 'target_audience', nullable: true }) targetAudience: string;
  @Column({ name: 'is_published', default: false }) isPublished: boolean;
  @Column({ name: 'thumbnail_url', nullable: true }) thumbnailUrl: string;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
  @UpdateDateColumn({ name: 'updated_at' }) updatedAt: Date;
}
