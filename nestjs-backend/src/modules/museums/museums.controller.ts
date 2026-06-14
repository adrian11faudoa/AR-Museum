import { Controller, Get, Param, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { Public }        from '../auth/decorators/public.decorator';
import { MuseumsService } from './museums.service';

@ApiTags('museums')
@Controller({ path: 'museums', version: '1' })
export class MuseumsController {
  constructor(private readonly museumsService: MuseumsService) {}

  @Get()
  @Public()
  @ApiOperation({ summary: 'List all active museums' })
  findAll() { return this.museumsService.findAll(); }

  @Get(':id')
  @Public()
  findOne(@Param('id') id: string) { return this.museumsService.findOne(id); }

  @Get(':id/galleries')
  @ApiBearerAuth('JWT')
  @UseGuards(JwtAuthGuard)
  getGalleries(@Param('id') id: string) { return this.museumsService.getGalleries(id); }
}
