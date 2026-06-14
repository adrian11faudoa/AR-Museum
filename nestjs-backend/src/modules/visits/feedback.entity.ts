import { Entity, PrimaryGeneratedColumn, Column, CreateDateColumn, Index } from 'typeorm';

@Entity('feedback')
@Index(['exhibitId'])
@Index(['museumId', 'createdAt'])
export class Feedback {
  @PrimaryGeneratedColumn('uuid') id: string;
  @Column({ name: 'user_id',    type: 'uuid', nullable: true }) userId:    string;
  @Column({ name: 'exhibit_id', type: 'uuid', nullable: true }) exhibitId: string;
  @Column({ name: 'visit_id',   type: 'uuid', nullable: true }) visitId:   string;
  @Column({ name: 'museum_id',  type: 'uuid' })                 museumId:  string;
  @Column({ type: 'smallint',  nullable: true }) rating:         number;
  @Column({ type: 'text',      nullable: true }) comment:        string;
  @Column({ name: 'sentiment_score', type: 'numeric', precision: 4, scale: 3, nullable: true }) sentimentScore: number;
  @CreateDateColumn({ name: 'created_at' }) createdAt: Date;
}
