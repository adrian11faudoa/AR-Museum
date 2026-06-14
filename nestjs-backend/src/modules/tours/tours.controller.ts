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
import { ToursService, CreateTourDto } from './tours.service';

@ApiTags('tours')
@ApiBearerAuth('JWT')
@Controller({ path: 'tours', version: '1' })
@UseGuards(JwtAuthGuard, MuseumGuard)
export class ToursController {
  constructor(private readonly toursService: ToursService) {}

  @Get()
  @ApiOperation({ summary: 'List published tours for this museum' })
  findAll(
    @CurrentMuseum() museumId: string,
    @Query('audience') audience?: string,
  ) { return this.toursService.findAll(museumId, audience); }

  @Get(':id')
  findOne(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentMuseum() museumId: string,
  ) { return this.toursService.findOne(id, museumId); }

  @Post()
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  create(@Body() dto: CreateTourDto, @CurrentMuseum() museumId: string) {
    return this.toursService.create(museumId, dto);
  }

  @Put(':id')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateTourDto,
    @CurrentMuseum() museumId: string,
  ) { return this.toursService.update(id, museumId, dto); }

  @Patch(':id/publish')
  @Roles(UserRole.CURATOR, UserRole.ADMIN)
  publish(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentMuseum() museumId: string,
  ) { return this.toursService.publish(id, museumId); }

  @Delete(':id')
  @Roles(UserRole.ADMIN)
  delete(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentMuseum() museumId: string,
  ) { return this.toursService.delete(id, museumId); }
}
