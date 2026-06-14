import {
  Entity, PrimaryGeneratedColumn, Column,
  ManyToOne, JoinColumn, CreateDateColumn, UpdateDateColumn,
} from 'typeorm';
import { Museum } from './museum.entity';

@Entity('galleries')
export class Gallery {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'museum_id', type: 'uuid' }) museumId: string;
  @Column({ length: 255 }) name: string;
  @Column({ type: 'smallint', default: 1 }) floor: number;
  @Column({ type: 'jsonb', nullable: true }) coordinates: Record<string, unknown>;
  @Column({ name: 'is_active', default: true }) isActive: boolean;
  @Column({ name: 'sort_order', default: 0 }) sortOrder: number;
  @ManyToOne(() => Museum) @JoinColumn({ name: 'museum_id' }) museum: Museum;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
  @UpdateDateColumn({ name: 'updated_at' }) updatedAt: Date;
}
