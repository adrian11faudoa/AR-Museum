import {
  Controller, Get, Post, Body, Param, Query,
  UseGuards, HttpCode, HttpStatus, Headers, ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiHeader } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { JwtAuthGuard }    from '../auth/guards/jwt-auth.guard';
import { MuseumGuard }     from '../auth/guards/museum.guard';
import { CurrentMuseum }   from '../auth/decorators/current-museum.decorator';
import { ExhibitsService, ExhibitQueryDto, RecognizeExhibitDto } from './exhibits.service';

@ApiTags('exhibits')
@ApiBearerAuth('JWT')
@Controller({ path: 'exhibits', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class ExhibitsController {
  constructor(private readonly exhibitsService: ExhibitsService) {}

  @Get()
  @ApiOperation({ summary: 'List exhibits for the current museum' })
  findAll(
    @Query() query: ExhibitQueryDto,
    @CurrentMuseum() museumId: string,
    @Headers('accept-language') lang?: string,
  ) { return this.exhibitsService.findAll(museumId, { ...query, lang: lang?.split(',')[0] ?? 'en' }); }

  @Get(':id')
  @ApiOperation({ summary: 'Get single exhibit with AR assets and localised content' })
  findOne(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentMuseum() museumId: string,
    @Headers('accept-language') lang?: string,
  ) { return this.exhibitsService.findOne(id, museumId, lang?.split(',')[0] ?? 'en'); }

  @Post('recognize')
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { ttl: 1000, limit: 5 } })
  @ApiOperation({ summary: 'Recognize exhibit from camera frame — routes to AWS Rekognition' })
  recognize(@Body() dto: RecognizeExhibitDto, @CurrentMuseum() museumId: string) {
    return this.exhibitsService.recognize({ ...dto, museumId });
  }
}
