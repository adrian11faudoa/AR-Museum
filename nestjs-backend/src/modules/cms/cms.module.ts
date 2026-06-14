import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule } from '@nestjs/config';
import { Exhibit, ExhibitContent } from '../exhibits/exhibit.entity';
import { CmsService }    from './cms.service';
import { CmsController } from './cms.controller';

@Module({
  imports:     [TypeOrmModule.forFeature([Exhibit, ExhibitContent]), ConfigModule],
  controllers: [CmsController],
  providers:   [CmsService],
})
export class CmsModule {}
