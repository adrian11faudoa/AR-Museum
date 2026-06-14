import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, UpdateDateColumn,
} from 'typeorm';

export enum SubscriptionTier {
  STARTER    = 'starter',
  GROWTH     = 'growth',
  ENTERPRISE = 'enterprise',
}

@Entity('museums')
export class Museum {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ length: 255 }) name: string;
  @Column({ length: 100, unique: true }) slug: string;
  @Column({ length: 50, default: 'UTC' }) timezone: string;
  @Column({ type: 'enum', enum: SubscriptionTier, default: SubscriptionTier.STARTER })
  subscriptionTier: SubscriptionTier;
  @Column({ type: 'jsonb', default: {} }) settings: Record<string, unknown>;
  @Column({ name: 'is_active', default: true }) isActive: boolean;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
  @UpdateDateColumn({ name: 'updated_at' }) updatedAt: Date;
}
