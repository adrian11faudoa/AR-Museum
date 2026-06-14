import { NestFactory } from '@nestjs/core';
import { ValidationPipe, VersioningType } from '@nestjs/common';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { ConfigService } from '@nestjs/config';
import helmet from 'helmet';
import compression from 'compression';
import { WINSTON_MODULE_NEST_PROVIDER } from 'nest-winston';
import * as AWSXRay from 'aws-xray-sdk-core';
import * as http from 'http';
import * as https from 'https';

import { AppModule } from './app.module';
import { AllExceptionsFilter } from './common/filters/all-exceptions.filter';
import { LoggingInterceptor } from './common/interceptors/logging.interceptor';
import { TransformInterceptor } from './common/interceptors/transform.interceptor';
import { HttpExceptionFilter } from './common/filters/http-exception.filter';

async function bootstrap() {
  // ── AWS X-Ray distributed tracing ────────────────────────
  if (process.env.NODE_ENV === 'production') {
    AWSXRay.captureHTTPsGlobal(http);
    AWSXRay.captureHTTPsGlobal(https);
    AWSXRay.setDefaultName('ar-museum-api');
  }

  const app = await NestFactory.create(AppModule, {
    bufferLogs: true,
  });

  const configService = app.get(ConfigService);
  const port          = configService.get<number>('PORT', 3000);
  const env           = configService.get<string>('NODE_ENV', 'development');

  // ── Logger ────────────────────────────────────────────────
  app.useLogger(app.get(WINSTON_MODULE_NEST_PROVIDER));

  // ── Security ──────────────────────────────────────────────
  app.use(helmet({
    crossOriginEmbedderPolicy: false, // AR assets need cross-origin
    contentSecurityPolicy: env === 'production' ? {
      directives: {
        defaultSrc:  ["'self'"],
        scriptSrc:   ["'self'"],
        styleSrc:    ["'self'", "'unsafe-inline'"],
        imgSrc:      ["'self'", 'data:', '*.cloudfront.net'],
        connectSrc:  ["'self'", '*.amazonaws.com', '*.cloudfront.net'],
        mediaSrc:    ["'self'", '*.cloudfront.net'],
      },
    } : false,
  }));

  // ── CORS ──────────────────────────────────────────────────
  const allowedOrigins = configService.get<string>('CORS_ORIGINS', '').split(',');
  app.enableCors({
    origin: (origin, callback) => {
      // Allow mobile apps (no origin) and listed web origins
      if (!origin || allowedOrigins.includes(origin) || env === 'development') {
        callback(null, true);
      } else {
        callback(new Error(`Origin ${origin} not allowed`));
      }
    },
    credentials:     true,
    methods:         ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders:  ['Content-Type', 'Authorization', 'X-Museum-ID', 'X-Request-ID', 'Accept-Language'],
    exposedHeaders:  ['X-Total-Count', 'X-Request-ID', 'X-Rate-Limit-Remaining'],
    maxAge:          3600,
  });

  // ── Compression ───────────────────────────────────────────
  app.use(compression());

  // ── API Versioning ────────────────────────────────────────
  app.enableVersioning({ type: VersioningType.URI, defaultVersion: '1' });
  app.setGlobalPrefix('api');

  // ── Validation ────────────────────────────────────────────
  app.useGlobalPipes(new ValidationPipe({
    whitelist:            true,
    forbidNonWhitelisted: true,
    transform:            true,
    transformOptions:     { enableImplicitConversion: true },
    stopAtFirstError:     false,
  }));

  // ── Global Filters & Interceptors ─────────────────────────
  app.useGlobalFilters(
    new AllExceptionsFilter(),
    new HttpExceptionFilter(),
  );
  app.useGlobalInterceptors(
    new LoggingInterceptor(),
    new TransformInterceptor(),
  );

  // ── Swagger (non-production only) ─────────────────────────
  if (env !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('AR Museum API')
      .setDescription('Augmented Reality Museum — REST API')
      .setVersion('1.0')
      .addBearerAuth({ type: 'http', scheme: 'bearer', bearerFormat: 'JWT' }, 'JWT')
      .addTag('auth',      'Authentication & authorization')
      .addTag('exhibits',  'Exhibit catalog and AR content')
      .addTag('ar-assets', 'AR 3D models, audio, and media')
      .addTag('users',     'User profiles and preferences')
      .addTag('visits',    'Visit sessions and interactions')
      .addTag('tours',     'Self-guided and curated tours')
      .addTag('analytics', 'Visitor analytics (staff only)')
      .addTag('cms',       'Content management (staff only)')
      .addTag('health',    'Health checks')
      .build();

    const document = SwaggerModule.createDocument(app, config);
    SwaggerModule.setup('api/docs', app, document, {
      swaggerOptions: {
        persistAuthorization: true,
        tagsSorter:           'alpha',
        operationsSorter:     'alpha',
      },
    });
  }

  // ── Graceful Shutdown ─────────────────────────────────────
  app.enableShutdownHooks();

  await app.listen(port, '0.0.0.0');
  console.log(`🚀 AR Museum API running on port ${port} [${env}]`);
  console.log(`📚 Swagger docs: http://localhost:${port}/api/docs`);
}

bootstrap().catch(console.error);
