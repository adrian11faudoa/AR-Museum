import {
  Controller, Get, Post, Patch, Body, Param, UseGuards, ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { CurrentUser }   from '../auth/decorators/current-user.decorator';
import { CurrentMuseum } from '../auth/decorators/current-museum.decorator';
import { VisitsService, StartVisitDto, SubmitFeedbackDto } from './visits.service';

@ApiTags('visits')
@ApiBearerAuth('JWT')
@Controller({ path: 'visits', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class VisitsController {
  constructor(private readonly visitsService: VisitsService) {}

  @Post()
  @ApiOperation({ summary: 'Start a new museum visit session' })
  start(@Body() dto: StartVisitDto, @CurrentUser() user: any, @CurrentMuseum() museumId: string) {
    return this.visitsService.startVisit(user.id, museumId, dto);
  }

  @Patch(':id/end')
  @ApiOperation({ summary: 'End the current visit session' })
  end(@Param('id', ParseUUIDPipe) id: string) {
    return this.visitsService.endVisit(id);
  }

  @Post('feedback')
  @ApiOperation({ summary: 'Submit exhibit star rating and comment' })
  feedback(@Body() dto: SubmitFeedbackDto, @CurrentUser() user: any, @CurrentMuseum() museumId: string) {
    return this.visitsService.submitFeedback(user.id, museumId, dto);
  }

  @Get('history')
  @ApiOperation({ summary: 'Get current user visit history' })
  history(@CurrentUser() user: any, @CurrentMuseum() museumId: string) {
    return this.visitsService.getVisitHistory(user.id, museumId);
  }
}
