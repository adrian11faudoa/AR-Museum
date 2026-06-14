import {
  Controller, Get, Put, Delete, Post,
  Body, Param, UseGuards, ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard }  from '../auth/guards/jwt-auth.guard';
import { MuseumGuard }   from '../auth/guards/museum.guard';
import { CurrentUser }   from '../auth/decorators/current-user.decorator';
import { UsersService, UpdateUserDto } from './users.service';
import { IsOptional, IsString } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';

class AddBookmarkDto {
  @ApiPropertyOptional() @IsString() exhibitId: string;
  @ApiPropertyOptional() @IsOptional() @IsString() notes?: string;
}

@ApiTags('users')
@ApiBearerAuth('JWT')
@Controller({ path: 'users', version: '1' })
@UseGuards(JwtAuthGuard)
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Get('me')
  @ApiOperation({ summary: 'Get current user profile' })
  getMe(@CurrentUser() user: any) { return this.usersService.findById(user.id); }

  @Put('me')
  @ApiOperation({ summary: 'Update current user preferences' })
  update(@CurrentUser() user: any, @Body() dto: UpdateUserDto) {
    return this.usersService.update(user.id, dto);
  }

  @Get('me/bookmarks')
  @ApiOperation({ summary: 'Get user bookmarks' })
  getBookmarks(@CurrentUser() user: any) { return this.usersService.getBookmarks(user.id); }

  @Post('me/bookmarks')
  @ApiOperation({ summary: 'Add exhibit bookmark' })
  addBookmark(@CurrentUser() user: any, @Body() dto: AddBookmarkDto) {
    return this.usersService.addBookmark(user.id, dto.exhibitId, dto.notes);
  }

  @Delete('me/bookmarks/:exhibitId')
  @ApiOperation({ summary: 'Remove exhibit bookmark' })
  removeBookmark(
    @CurrentUser() user: any,
    @Param('exhibitId', ParseUUIDPipe) exhibitId: string,
  ) { return this.usersService.removeBookmark(user.id, exhibitId); }
}
