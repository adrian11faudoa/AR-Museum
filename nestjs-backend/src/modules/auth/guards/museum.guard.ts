import { Injectable, CanActivate, ExecutionContext, ForbiddenException, BadRequestException } from '@nestjs/common';
import { UserRole } from '../../users/user.entity';

@Injectable()
export class MuseumGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request  = context.switchToHttp().getRequest();
    const user     = request.user;
    const museumId = request.headers['x-museum-id'] as string;
    if (!museumId) throw new BadRequestException('X-Museum-ID header is required');
    if (user?.role !== UserRole.ADMIN && user?.museumId && user.museumId !== museumId)
      throw new ForbiddenException('Access to this museum is not permitted');
    request.museumId = museumId;
    return true;
  }
}
