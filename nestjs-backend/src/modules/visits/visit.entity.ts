import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, Index,
} from 'typeorm';

@Entity('visits')
@Index(['museumId', 'startedAt'])
export class Visit {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'user_id',   type: 'uuid', nullable: true }) @Index() userId:    string;
  @Column({ name: 'museum_id', type: 'uuid' })                           museumId:  string;
  @Column({ name: 'started_at', type: 'timestamptz', default: () => 'NOW()' }) startedAt: Date;
  @Column({ name: 'ended_at',   type: 'timestamptz', nullable: true }) endedAt:   Date;
  @Column({ name: 'device_os',   nullable: true }) deviceOs:   string;
  @Column({ name: 'app_version', nullable: true }) appVersion: string;
  @Column({ name: 'ticket_ref',  nullable: true }) ticketRef:  string;
}
