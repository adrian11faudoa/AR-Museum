import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { passportJwtSecret } from 'jwks-rsa';
import { ConfigService } from '@nestjs/config';
import { UsersService } from '../../users/users.service';
import { UserRole } from '../../users/user.entity';

interface CognitoPayload {
  sub: string;
  email: string;
  locale?: string;
  'cognito:groups'?: string[];
  'custom:museum_id'?: string;
}

@Injectable()
export class CognitoJwtStrategy extends PassportStrategy(Strategy) {
  constructor(
    config: ConfigService,
    private readonly usersService: UsersService,
  ) {
    const region     = config.get<string>('AWS_REGION', 'us-east-1');
    const userPoolId = config.get<string>('COGNITO_USER_POOL_ID', '');
    super({
      secretOrKeyProvider: passportJwtSecret({
        cache: true, rateLimit: true, jwksRequestsPerMinute: 5,
        jwksUri: `https://cognito-idp.${region}.amazonaws.com/${userPoolId}/.well-known/jwks.json`,
      }),
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      issuer:         `https://cognito-idp.${region}.amazonaws.com/${userPoolId}`,
      algorithms:     ['RS256'],
    });
  }

  async validate(payload: CognitoPayload) {
    const groups  = payload['cognito:groups'] ?? [];
    const role    = groups.includes('admin')   ? UserRole.ADMIN
                  : groups.includes('curator') ? UserRole.CURATOR
                  : groups.includes('editor')  ? UserRole.EDITOR
                  : UserRole.VISITOR;

    const user = await this.usersService.upsertFromCognito({
      cognitoSub: payload.sub,
      email:      payload.email,
      role,
      museumId:   payload['custom:museum_id'],
    });

    return { id: user.id, sub: payload.sub, email: payload.email, role: user.role, museumId: user.museumId };
  }
}
