import {
  Injectable, NestInterceptor, ExecutionContext,
  CallHandler, Logger,
} from '@nestjs/common';
import { Observable, tap } from 'rxjs';
import { Request } from 'express';

@Injectable()
export class LoggingInterceptor implements NestInterceptor {
  private readonly logger = new Logger('HTTP');

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const req   = context.switchToHttp().getRequest<Request>();
    const start = Date.now();
    const reqId = (req.headers['x-request-id'] as string) || crypto.randomUUID();

    return next.handle().pipe(
      tap(() => {
        const ms  = Date.now() - start;
        const res = context.switchToHttp().getResponse();
        this.logger.log(`${req.method} ${req.url} ${res.statusCode} +${ms}ms [${reqId}]`);
      }),
    );
  }
}
