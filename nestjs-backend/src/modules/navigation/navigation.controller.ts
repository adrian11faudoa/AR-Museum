import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { CurrentMuseum } from '../auth/decorators/current-museum.decorator';
import { NavigationService } from './navigation.service';

@ApiTags('navigation')
@ApiBearerAuth('JWT')
@Controller({ path: 'navigation', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class NavigationController {
  constructor(private readonly navService: NavigationService) {}

  @Get('route')
  @ApiOperation({ summary: 'Get indoor AR navigation route between two points' })
  getRoute(
    @Query('from')      from:      string,
    @Query('exhibitId') exhibitId: string,
    @CurrentMuseum()    museumId:  string,
  ) { return this.navService.getRoute(museumId, from, exhibitId); }

  @Get('floor-plan')
  @ApiOperation({ summary: 'Get floor plan node graph for indoor positioning' })
  getFloorPlan(
    @Query('floor')  floor:    number,
    @CurrentMuseum() museumId: string,
  ) { return this.navService.getFloorPlan(museumId, floor); }
}
