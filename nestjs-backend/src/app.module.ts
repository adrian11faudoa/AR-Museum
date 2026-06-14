import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ThrottlerModule, ThrottlerGuard } from '@nestjs/throttler';
import { CacheModule } from '@nestjs/cache-manager';
import { APP_GUARD } from '@nestjs/core';
import { WinstonModule } from 'nest-winston';
import * as winston from 'winston';

import appConfig      from './config/app.config';
import awsConfig      from './config/aws.config';
import databaseConfig from './config/database.config';

import { AuthModule }          from './modules/auth/auth.module';
import { MuseumsModule }       from './modules/museums/museums.module';
import { ExhibitsModule }      from './modules/exhibits/exhibits.module';
import { ArAssetsModule }      from './modules/ar-assets/ar-assets.module';
import { UsersModule }         from './modules/users/users.module';
import { VisitsModule }        from './modules/visits/visits.module';
import { ToursModule }         from './modules/tours/tours.module';
import { AnalyticsModule }     from './modules/analytics/analytics.module';
import { CmsModule }           from './modules/cms/cms.module';
import { NavigationModule }    from './modules/navigation/navigation.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { HealthModule }        from './modules/health/health.module';

@Module({
  imports: [
    // ── Config ──────────────────────────────────────────────
    ConfigModule.forRoot({
      isGlobal:   true,
      load:       [appConfig, awsConfig, databaseConfig],
      envFilePath: ['.env.local', '.env'],
    }),

    // ── Logger ──────────────────────────────────────────────
    WinstonModule.forRootAsync({
      useFactory: (config: ConfigService) => ({
        transports: [
          new winston.transports.Console({
            level:  config.get('NODE_ENV') === 'production' ? 'info' : 'debug',
            format: winston.format.combine(
              winston.format.timestamp(),
              winston.format.colorize(),
              winston.format.printf(({ timestamp, level, message, context }) =>
                `${timestamp} [${context ?? 'App'}] ${level}: ${message}`),
            ),
          }),
        ],
      }),
      inject: [ConfigService],
    }),

    // ── Database ─────────────────────────────────────────────
    TypeOrmModule.forRootAsync({
      useFactory: (config: ConfigService) => ({
        type:             'postgres',
        url:              config.get<string>('DATABASE_URL'),
        autoLoadEntities: true,
        synchronize:      false,
        ssl: config.get('NODE_ENV') === 'production' ? { rejectUnauthorized: true } : false,
        extra: { max: 20, min: 5, idleTimeoutMillis: 30000, connectionTimeoutMillis: 5000 },
        logging:          config.get('NODE_ENV') === 'development',
      }),
      inject: [ConfigService],
    }),

    // ── Cache ────────────────────────────────────────────────
    CacheModule.registerAsync({
      isGlobal: true,
      useFactory: (config: ConfigService) => ({
        ttl:      300,
        max:      1000,
        host:     config.get<string>('REDIS_HOST', 'localhost'),
        port:     config.get<number>('REDIS_PORT', 6379),
        password: config.get<string>('REDIS_AUTH_TOKEN') || undefined,
        tls:      config.get('NODE_ENV') === 'production' ? {} : undefined,
      }),
      inject: [ConfigService],
    }),

    // ── Rate Limiting ────────────────────────────────────────
    ThrottlerModule.forRoot([
      { name: 'short',  ttl:  1000, limit: 10  },
      { name: 'medium', ttl: 10000, limit: 50  },
      { name: 'long',   ttl: 60000, limit: 200 },
    ]),

    // ── Feature Modules ──────────────────────────────────────
    HealthModule,
    AuthModule,
    MuseumsModule,
    ExhibitsModule,
    ArAssetsModule,
    UsersModule,
    VisitsModule,
    ToursModule,
    AnalyticsModule,
    CmsModule,
    NavigationModule,
    NotificationsModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: ThrottlerGuard },
  ],
})
export class AppModule {}
