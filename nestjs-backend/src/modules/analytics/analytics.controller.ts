import {
  Controller, Get, Post, Body, Query, Param, UseGuards,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { RolesGuard }    from '../auth/guards/roles.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { Roles }         from '../auth/decorators/roles.decorator';
import { CurrentMuseum } from '../auth/decorators/current-museum.decorator';
import { UserRole }      from '../users/user.entity';
import { AnalyticsService, LogInteractionDto, AnalyticsDashboardDto } from './analytics.service';

@ApiTags('analytics')
@ApiBearerAuth('JWT')
@Controller({ path: 'analytics', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class AnalyticsController {
  constructor(private readonly analyticsService: AnalyticsService) {}

  @Post('interactions')
  @ApiOperation({ summary: 'Log a visitor interaction event (fire-and-forget)' })
  logInteraction(
    @Body() dto: LogInteractionDto,
    @CurrentMuseum() museumId: string,
  ) {
    return this.analyticsService.logInteraction(museumId, dto);
  }

  @Get('dashboard')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  @ApiOperation({ summary: 'Museum analytics dashboard — staff only' })
  getDashboard(
    @Query() query: AnalyticsDashboardDto,
    @CurrentMuseum() museumId: string,
  ) {
    return this.analyticsService.getDashboard(museumId, query);
  }

  @Get('heatmap/:floor')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  @ApiOperation({ summary: 'Visitor movement heatmap per floor' })
  getHeatmap(
    @Param('floor') floor: number,
    @Query('from') from: string,
    @Query('to')   to:   string,
    @CurrentMuseum() museumId: string,
  ) {
    return this.analyticsService.getHeatmap(museumId, floor, new Date(from), new Date(to));
  }
}
