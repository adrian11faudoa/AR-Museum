import {
  Entity, PrimaryGeneratedColumn, Column, Index,
} from 'typeorm';

@Entity('interactions')
@Index(['museumId', 'createdAt'])
@Index(['exhibitId'])
@Index(['visitId'])
export class Interaction {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'visit_id',   type: 'uuid', nullable: true }) visitId:   string;
  @Column({ name: 'museum_id',  type: 'uuid' })                 museumId:  string;
  @Column({ name: 'exhibit_id', type: 'uuid', nullable: true }) exhibitId: string;
  @Column({ name: 'session_id', nullable: true })               sessionId: string;
  @Column({ name: 'interaction_type', length: 60 })             interactionType: string;
  @Column({ name: 'duration_sec', type: 'int', nullable: true }) durationSec: number;
  @Column({ type: 'jsonb', nullable: true }) metadata:    Record<string, unknown>;
  @Column({ name: 'device_os',   nullable: true }) deviceOs:   string;
  @Column({ name: 'app_version', nullable: true }) appVersion: string;
  @Column({ name: 'geolocation', type: 'jsonb', nullable: true })
  geolocation: { x: number; y: number; floor: number };
  @Column({ name: 'created_at', type: 'timestamptz', default: () => 'NOW()' })
  @Index()
  createdAt: Date;
}
