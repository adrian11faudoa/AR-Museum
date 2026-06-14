import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule } from '@nestjs/config';
import { Exhibit, ExhibitContent } from './exhibit.entity';
import { ExhibitCategory } from './exhibit.entity';
import { ExhibitsService }    from './exhibits.service';
import { ExhibitsController } from './exhibits.controller';

export { Exhibit, ExhibitContent, ExhibitCategory };

@Module({
  imports:     [TypeOrmModule.forFeature([Exhibit, ExhibitContent]), ConfigModule],
  controllers: [ExhibitsController],
  providers:   [ExhibitsService],
  exports:     [ExhibitsService, TypeOrmModule],
})
export class ExhibitsModule {}
