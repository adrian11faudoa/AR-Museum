import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { IsString, IsOptional, IsUUID, IsNumber, Min, Max } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Visit }    from './visit.entity';
import { Feedback } from './feedback.entity';

export class StartVisitDto {
  @ApiPropertyOptional() @IsOptional() @IsString() deviceOs?:   string;
  @ApiPropertyOptional() @IsOptional() @IsString() appVersion?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() ticketRef?:  string;
}

export class SubmitFeedbackDto {
  @ApiProperty() @IsUUID()              exhibitId: string;
  @ApiProperty() @IsUUID()              visitId:   string;
  @ApiProperty() @IsNumber() @Min(1) @Max(5) rating: number;
  @ApiPropertyOptional() @IsOptional() @IsString() comment?: string;
}

@Injectable()
export class VisitsService {
  constructor(
    @InjectRepository(Visit)    private readonly visitRepo:    Repository<Visit>,
    @InjectRepository(Feedback) private readonly feedbackRepo: Repository<Feedback>,
  ) {}

  async startVisit(userId: string, museumId: string, dto: StartVisitDto) {
    const visit = this.visitRepo.create({ userId, museumId, ...dto });
    return this.visitRepo.save(visit);
  }

  async endVisit(visitId: string) {
    await this.visitRepo.update(visitId, { endedAt: new Date() });
    return { visitId, endedAt: new Date() };
  }

  async submitFeedback(userId: string, museumId: string, dto: SubmitFeedbackDto) {
    const feedback = this.feedbackRepo.create({ userId, museumId, ...dto });
    const saved    = await this.feedbackRepo.save(feedback);
    // Async update avg_rating
    this.feedbackRepo.query(
      `UPDATE exhibits SET avg_rating = (
        SELECT ROUND(AVG(rating)::numeric, 2) FROM feedback WHERE exhibit_id = $1 AND rating IS NOT NULL
      ) WHERE id = $1`,
      [dto.exhibitId],
    ).catch(() => {});
    return saved;
  }

  async getVisitHistory(userId: string, museumId: string) {
    return this.visitRepo.find({
      where: { userId, museumId },
      order: { startedAt: 'DESC' },
      take:  20,
    });
  }

  async getVisit(id: string) {
    const v = await this.visitRepo.findOne({ where: { id } });
    if (!v) throw new NotFoundException(`Visit ${id} not found`);
    return v;
  }
}
