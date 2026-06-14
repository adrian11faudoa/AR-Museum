import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule } from '@nestjs/config';
import { Interaction }         from './interaction.entity';
import { AnalyticsService }    from './analytics.service';
import { AnalyticsController } from './analytics.controller';

@Module({
  imports:     [TypeOrmModule.forFeature([Interaction]), ConfigModule],
  controllers: [AnalyticsController],
  providers:   [AnalyticsService],
  exports:     [AnalyticsService],
})
export class AnalyticsModule {}
