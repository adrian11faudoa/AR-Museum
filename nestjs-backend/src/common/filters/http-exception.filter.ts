import { ExceptionFilter, Catch, ArgumentsHost, HttpException, Logger } from '@nestjs/common';
import { Request, Response } from 'express';

@Catch(HttpException)
export class HttpExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(HttpExceptionFilter.name);

  catch(exception: HttpException, host: ArgumentsHost) {
    const ctx     = host.switchToHttp();
    const res     = ctx.getResponse<Response>();
    const req     = ctx.getRequest<Request>();
    const status  = exception.getStatus();
    const response = exception.getResponse();

    const body = typeof response === 'string'
      ? { message: response }
      : (response as object);

    if (status >= 400 && status < 500) {
      this.logger.warn(`${status} ${req.method} ${req.url}`);
    }

    res.status(status).json({
      statusCode: status,
      timestamp:  new Date().toISOString(),
      path:       req.url,
      ...body,
    });
  }
}
