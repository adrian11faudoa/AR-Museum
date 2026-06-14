import { Module } from '@nestjs/common';
import { PassportModule } from '@nestjs/passport';
import { UsersModule } from '../users/users.module';
import { CognitoJwtStrategy } from './strategies/cognito-jwt.strategy';
import { AuthController }     from './auth.controller';
import { AuthService }        from './auth.service';
import { JwtAuthGuard }       from './guards/jwt-auth.guard';
import { RolesGuard }         from './guards/roles.guard';
import { MuseumGuard }        from './guards/museum.guard';

@Module({
  imports:     [PassportModule.register({ defaultStrategy: 'jwt' }), UsersModule],
  controllers: [AuthController],
  providers:   [AuthService, CognitoJwtStrategy, JwtAuthGuard, RolesGuard, MuseumGuard],
  exports:     [AuthService, JwtAuthGuard, RolesGuard, MuseumGuard],
})
export class AuthModule {}
