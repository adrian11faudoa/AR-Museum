import { Injectable } from '@nestjs/common';
import { ThrottlerGuard } from '@nestjs/throttler';

@Injectable()
export class CustomThrottlerGuard extends ThrottlerGuard {
  protected async getTracker(req: Record<string, unknown>): Promise<string> {
    // Track by user ID when authenticated, else by IP
    const user = (req as any).user;
    return user?.id || (req.ip as string);
  }
}
