import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Museum }  from './museum.entity';
import { Gallery } from './gallery.entity';

@Injectable()
export class MuseumsService {
  constructor(
    @InjectRepository(Museum)  private readonly museumRepo:  Repository<Museum>,
    @InjectRepository(Gallery) private readonly galleryRepo: Repository<Gallery>,
  ) {}

  async findAll()                        { return this.museumRepo.find({ where: { isActive: true } }); }
  async findOne(id: string)              {
    const m = await this.museumRepo.findOne({ where: { id } });
    if (!m) throw new NotFoundException(`Museum ${id} not found`);
    return m;
  }
  async findBySlug(slug: string)         {
    const m = await this.museumRepo.findOne({ where: { slug } });
    if (!m) throw new NotFoundException(`Museum ${slug} not found`);
    return m;
  }
  async getGalleries(museumId: string)   {
    return this.galleryRepo.find({ where: { museumId, isActive: true }, order: { sortOrder: 'ASC' } });
  }
}
