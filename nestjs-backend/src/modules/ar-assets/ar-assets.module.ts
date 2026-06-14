import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ConfigModule } from '@nestjs/config';
import { ArAsset } from './ar-asset.entity';
import { ArAssetsService }    from './ar-assets.service';
import { ArAssetsController } from './ar-assets.controller';

@Module({
  imports:     [TypeOrmModule.forFeature([ArAsset]), ConfigModule],
  controllers: [ArAssetsController],
  providers:   [ArAssetsService],
  exports:     [ArAssetsService],
})
export class ArAssetsModule {}
