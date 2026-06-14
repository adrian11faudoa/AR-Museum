import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, UpdateDateColumn, Index,
} from 'typeorm';

export enum UserRole {
  VISITOR = 'visitor',
  EDITOR  = 'editor',
  CURATOR = 'curator',
  ADMIN   = 'admin',
}

@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'cognito_sub', unique: true }) @Index() cognitoSub: string;
  @Column({ unique: true }) email: string;
  @Column({ name: 'preferred_language', default: 'en' }) preferredLanguage: string;
  @Column({ type: 'enum', enum: UserRole, default: UserRole.VISITOR }) role: UserRole;
  @Column({ name: 'museum_id', type: 'uuid', nullable: true }) museumId: string;
  @Column({ name: 'accessibility_prefs', type: 'jsonb', default: {} }) accessibilityPrefs: Record<string, unknown>;
  @Column({ name: 'push_token', nullable: true }) pushToken: string;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
  @UpdateDateColumn({ name: 'updated_at' }) updatedAt: Date;
}
