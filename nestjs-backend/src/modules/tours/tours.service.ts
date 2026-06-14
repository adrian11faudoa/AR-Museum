import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Tour } from './tour.entity';
import { IsString, IsOptional, IsBoolean, IsArray, IsNumber } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateTourDto {
  @ApiProperty()  @IsString()  name: string;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() isSelfGuided?:    boolean;
  @ApiPropertyOptional() @IsOptional() @IsArray()   exhibitSequence?: any[];
  @ApiPropertyOptional() @IsOptional() @IsNumber()  estimatedDurationMin?: number;
  @ApiPropertyOptional() @IsOptional() @IsString()  targetAudience?:  string;
  @ApiPropertyOptional() @IsOptional() @IsString()  thumbnailUrl?:    string;
}

@Injectable()
export class ToursService {
  constructor(@InjectRepository(Tour) private readonly tourRepo: Repository<Tour>) {}

  async findAll(museumId: string, audience?: string) {
    const qb = this.tourRepo.createQueryBuilder('t')
      .where('t.museum_id = :museumId AND t.is_published = true', { museumId });
    if (audience) qb.andWhere('t.target_audience = :audience', { audience });
    return qb.orderBy('t.name').getMany();
  }

  async findOne(id: string, museumId: string) {
    const tour = await this.tourRepo.findOne({ where: { id, museumId } });
    if (!tour) throw new NotFoundException(`Tour ${id} not found`);
    return tour;
  }

  async create(museumId: string, dto: CreateTourDto) {
    return this.tourRepo.save(this.tourRepo.create({ museumId, ...dto }));
  }

  async update(id: string, museumId: string, dto: Partial<CreateTourDto>) {
    const tour = await this.findOne(id, museumId);
    Object.assign(tour, dto);
    return this.tourRepo.save(tour);
  }

  async publish(id: string, museumId: string) {
    return this.update(id, museumId, { isSelfGuided: true });
  }

  async delete(id: string, museumId: string) {
    await this.findOne(id, museumId);
    await this.tourRepo.delete(id);
    return { deleted: true, id };
  }
}
