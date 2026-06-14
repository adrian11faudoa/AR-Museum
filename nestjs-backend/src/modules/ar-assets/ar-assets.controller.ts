import {
  Controller, Get, Post, Delete, Body, Param, Query, UseGuards, ParseUUIDPipe, HttpCode, HttpStatus,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { RolesGuard }    from '../auth/guards/roles.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { Roles }         from '../auth/decorators/roles.decorator';
import { CurrentMuseum } from '../auth/decorators/current-museum.decorator';
import { UserRole }      from '../users/user.entity';
import { ArAssetsService, GetPresignedUploadUrlDto, ConfirmAssetUploadDto } from './ar-assets.service';

@ApiTags('ar-assets')
@ApiBearerAuth('JWT')
@Controller({ path: 'ar-assets', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class ArAssetsController {
  constructor(private readonly arAssetsService: ArAssetsService) {}

  @Get('exhibit/:exhibitId')
  @ApiOperation({ summary: 'Get AR asset URLs for an exhibit (platform-aware)' })
  getExhibitAssets(
    @Param('exhibitId', ParseUUIDPipe) exhibitId: string,
    @Query('platform') platform?: 'ios' | 'android',
  ) { return this.arAssetsService.getExhibitAssetUrls(exhibitId, platform); }

  @Post('presigned-upload')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  @ApiOperation({ summary: 'Get pre-signed S3 upload URL (CMS staff only)' })
  getPresignedUploadUrl(@Body() dto: GetPresignedUploadUrlDto, @CurrentMuseum() museumId: string) {
    return this.arAssetsService.getPresignedUploadUrl(museumId, dto);
  }

  @Post('confirm-upload')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  @ApiOperation({ summary: 'Confirm upload complete and register asset' })
  confirmUpload(@Body() dto: ConfirmAssetUploadDto) {
    return this.arAssetsService.confirmUpload(dto);
  }

  @Delete(':assetId')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete AR asset from S3 and database' })
  deleteAsset(@Param('assetId', ParseUUIDPipe) assetId: string) {
    return this.arAssetsService.deleteAsset(assetId);
  }
}
