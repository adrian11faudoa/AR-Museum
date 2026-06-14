import {
  Controller, Get, Post, Put, Delete, Patch,
  Body, Param, Query, UseGuards, ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { RolesGuard }    from '../auth/guards/roles.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { Roles }         from '../auth/decorators/roles.decorator';
import { CurrentMuseum } from '../auth/decorators/current-museum.decorator';
import { UserRole }      from '../users/user.entity';
import { CmsService, CreateExhibitDto, UpdateExhibitDto, UpsertContentDto } from './cms.service';

@ApiTags('cms')
@ApiBearerAuth('JWT')
@Controller({ path: 'cms', version: '1' })
@UseGuards(JwtAuthGuard, RolesGuard, MuseumGuard)
@Roles(UserRole.CURATOR, UserRole.ADMIN)
export class CmsController {
  constructor(private readonly cmsService: CmsService) {}

  @Get('exhibits')
  @ApiOperation({ summary: 'List all exhibits for CMS (published + drafts)' })
  listExhibits(
    @CurrentMuseum() museumId: string,
    @Query('page')  page?:  number,
    @Query('limit') limit?: number,
  ) { return this.cmsService.listExhibits(museumId, page, limit); }

  @Post('exhibits')
  @ApiOperation({ summary: 'Create a new exhibit' })
  create(@Body() dto: CreateExhibitDto, @CurrentMuseum() museumId: string) {
    return this.cmsService.createExhibit(museumId, dto);
  }

  @Put('exhibits/:id')
  @ApiOperation({ summary: 'Update exhibit metadata' })
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateExhibitDto,
    @CurrentMuseum() museumId: string,
  ) { return this.cmsService.updateExhibit(id, museumId, dto); }

  @Delete('exhibits/:id')
  @Roles(UserRole.ADMIN)
  @ApiOperation({ summary: 'Delete exhibit (admin only)' })
  delete(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentMuseum() museumId: string,
  ) { return this.cmsService.deleteExhibit(id, museumId); }

  @Post('exhibits/:id/content')
  @ApiOperation({ summary: 'Add or update localised content for an exhibit' })
  upsertContent(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpsertContentDto,
  ) { return this.cmsService.upsertContent(id, dto); }
}
