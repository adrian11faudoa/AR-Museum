import { Injectable } from '@nestjs/common';

@Injectable()
export class AuthService {
  // Auth is handled by Cognito + JWT strategy.
  // This service can be extended for token refresh, device registration, etc.
  getProfile(user: any) { return user; }
}
