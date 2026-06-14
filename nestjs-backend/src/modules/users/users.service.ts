import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User, UserRole } from './user.entity';
import { IsOptional, IsString, IsObject } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';

export class UpdateUserDto {
  @ApiPropertyOptional() @IsOptional() @IsString() preferredLanguage?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() pushToken?: string;
  @ApiPropertyOptional() @IsOptional() @IsObject() accessibilityPrefs?: Record<string, unknown>;
}

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User) private readonly userRepo: Repository<User>,
  ) {}

  async findById(id: string): Promise<User> {
    const user = await this.userRepo.findOne({ where: { id } });
    if (!user) throw new NotFoundException(`User ${id} not found`);
    return user;
  }

  async findByCognitoSub(sub: string): Promise<User | null> {
    return this.userRepo.findOne({ where: { cognitoSub: sub } });
  }

  async upsertFromCognito(data: {
    cognitoSub: string; email: string; role: UserRole; museumId?: string;
  }): Promise<User> {
    let user = await this.findByCognitoSub(data.cognitoSub);
    if (!user) {
      user = this.userRepo.create(data);
      return this.userRepo.save(user);
    }
    return user;
  }

  async update(id: string, dto: UpdateUserDto): Promise<User> {
    await this.userRepo.update(id, dto);
    return this.findById(id);
  }

  async getBookmarks(userId: string) {
    return this.userRepo.query(
      `SELECT b.*, e.name as exhibit_name
       FROM bookmarks b JOIN exhibits e ON e.id = b.exhibit_id
       WHERE b.user_id = $1 ORDER BY b.created_at DESC`,
      [userId],
    );
  }

  async addBookmark(userId: string, exhibitId: string, notes?: string) {
    await this.userRepo.query(
      `INSERT INTO bookmarks (user_id, exhibit_id, notes)
       VALUES ($1, $2, $3) ON CONFLICT (user_id, exhibit_id) DO UPDATE SET notes = $3`,
      [userId, exhibitId, notes ?? null],
    );
    return { bookmarked: true, exhibitId };
  }

  async removeBookmark(userId: string, exhibitId: string) {
    await this.userRepo.query(
      `DELETE FROM bookmarks WHERE user_id = $1 AND exhibit_id = $2`,
      [userId, exhibitId],
    );
    return { bookmarked: false, exhibitId };
  }
}
