import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Museum }  from './museum.entity';
import { Gallery } from './gallery.entity';
import { MuseumsService }    from './museums.service';
import { MuseumsController } from './museums.controller';

@Module({
  imports:     [TypeOrmModule.forFeature([Museum, Gallery])],
  controllers: [MuseumsController],
  providers:   [MuseumsService],
  exports:     [MuseumsService],
})
export class MuseumsModule {}
