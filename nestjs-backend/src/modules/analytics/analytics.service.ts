import { Injectable, Logger, OnModuleDestroy } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, DataSource } from 'typeorm';
import { CACHE_MANAGER } from '@nestjs/cache-manager';
import { Inject } from '@nestjs/common';
import { Cache } from 'cache-manager';
import { IsString, IsOptional, IsUUID, IsNumber } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { KinesisClient, PutRecordsCommand, PutRecordsRequestEntry } from '@aws-sdk/client-kinesis';
import { Interaction } from './interaction.entity';

export class LogInteractionDto {
  @ApiPropertyOptional() @IsOptional() @IsUUID()   visitId?:        string;
  @ApiPropertyOptional() @IsOptional() @IsUUID()   exhibitId?:      string;
  @ApiProperty()         @IsString()               sessionId:       string;
  @ApiProperty()         @IsString()               interactionType: string;
  @ApiPropertyOptional() @IsOptional() @IsNumber() durationSec?:    number;
  @ApiPropertyOptional() @IsOptional()             metadata?:       Record<string, unknown>;
  @ApiPropertyOptional() @IsOptional() @IsString() deviceOs?:       string;
  @ApiPropertyOptional() @IsOptional() @IsString() appVersion?:     string;
  @ApiPropertyOptional() @IsOptional()             geolocation?:    { x: number; y: number; floor: number };
}

export class AnalyticsDashboardDto {
  @ApiProperty()         from:         string;
  @ApiProperty()         to:           string;
  @ApiPropertyOptional() granularity?: 'hour' | 'day' | 'week' | 'month';
}

@Injectable()
export class AnalyticsService implements OnModuleDestroy {
  private readonly logger      = new Logger(AnalyticsService.name);
  private readonly kinesis:      KinesisClient;
  private readonly streamName:   string;
  private readonly buffer:       PutRecordsRequestEntry[] = [];
  private flushTimer?:           NodeJS.Timeout;

  constructor(
    @InjectRepository(Interaction)
    private readonly interactionRepo: Repository<Interaction>,

    private readonly dataSource:  DataSource,
    private readonly config:      ConfigService,

    @Inject(CACHE_MANAGER)
    private readonly cache: Cache,
  ) {
    this.kinesis    = new KinesisClient({ region: config.get('AWS_REGION', 'us-east-1') });
    this.streamName = config.get<string>('KINESIS_STREAM_NAME', 'ar-museum-visitor-events');
    this.flushTimer = setInterval(() => this.flushBuffer(), 2000);
  }

  // ── Log interaction ─────────────────────────────────────────
  async logInteraction(museumId: string, dto: LogInteractionDto): Promise<void> {
    const interaction = this.interactionRepo.create({ museumId, ...dto });
    await this.interactionRepo.save(interaction);

    this.buffer.push({
      Data:         Buffer.from(JSON.stringify({
        eventType:  dto.interactionType,
        museumId,
        exhibitId:  dto.exhibitId,
        sessionId:  dto.sessionId,
        timestamp:  new Date().toISOString(),
        metadata:   dto.metadata,
      }), 'utf-8'),
      PartitionKey: museumId,
    });
  }

  // ── Dashboard ───────────────────────────────────────────────
  async getDashboard(museumId: string, query: AnalyticsDashboardDto) {
    const cacheKey = `dashboard:${museumId}:${query.from}:${query.to}`;
    const cached   = await this.cache.get(cacheKey);
    if (cached) return cached;

    const [visitStats, topExhibits, interactionBreakdown, deviceBreakdown, hourlyDist] =
      await Promise.all([
        this.getVisitStats(museumId, query),
        this.getTopExhibits(museumId, query),
        this.getInteractionBreakdown(museumId, query),
        this.getDeviceBreakdown(museumId, query),
        this.getHourlyDistribution(museumId, query),
      ]);

    const result = { visitStats, topExhibits, interactionBreakdown, deviceBreakdown, hourlyDist, generatedAt: new Date().toISOString() };
    await this.cache.set(cacheKey, result, 60);
    return result;
  }

  // ── Heatmap ─────────────────────────────────────────────────
  async getHeatmap(museumId: string, floor: number, from: Date, to: Date) {
    const cacheKey = `heatmap:${museumId}:floor${floor}:${from.toISOString().slice(0, 10)}`;
    const cached   = await this.cache.get(cacheKey);
    if (cached) return cached;

    const raw = await this.dataSource.query(`
      SELECT
        ROUND(CAST((geolocation->>'x') AS NUMERIC))::int AS grid_x,
        ROUND(CAST((geolocation->>'y') AS NUMERIC))::int AS grid_y,
        COUNT(*)                                          AS count
      FROM interactions
      WHERE museum_id   = $1
        AND created_at  BETWEEN $2 AND $3
        AND geolocation IS NOT NULL
        AND CAST(geolocation->>'floor' AS INT) = $4
      GROUP BY grid_x, grid_y
      ORDER BY count DESC
    `, [museumId, from, to, floor]);

    const result = { floor, grid: raw, from, to };
    await this.cache.set(cacheKey, result, 300);
    return result;
  }

  // ── Private helpers ─────────────────────────────────────────
  private async getVisitStats(museumId: string, q: AnalyticsDashboardDto) {
    const rows = await this.dataSource.query(`
      SELECT
        COUNT(DISTINCT visit_id)                                         AS total_visits,
        COUNT(*)                                                         AS total_interactions,
        AVG(duration_sec) FILTER (WHERE duration_sec > 0)               AS avg_interaction_sec,
        COUNT(*) FILTER (WHERE interaction_type = 'ar_recognized')      AS ar_recognitions,
        COUNT(*) FILTER (WHERE interaction_type = 'quiz_completed')     AS quizzes_completed,
        COUNT(*) FILTER (WHERE interaction_type = 'tour_completed')     AS tours_completed
      FROM interactions
      WHERE museum_id = $1 AND created_at BETWEEN $2 AND $3
    `, [museumId, q.from, q.to]);
    return rows[0];
  }

  private async getTopExhibits(museumId: string, q: AnalyticsDashboardDto) {
    return this.dataSource.query(`
      SELECT
        i.exhibit_id,
        e.name                                                            AS exhibit_name,
        COUNT(*)                                                          AS total_interactions,
        COUNT(DISTINCT i.visit_id)                                        AS unique_visitors,
        ROUND(AVG(i.duration_sec))                                        AS avg_dwell_sec,
        COUNT(*) FILTER (WHERE i.interaction_type = 'audio_completed')   AS audio_completions,
        COUNT(*) FILTER (WHERE i.interaction_type = 'quiz_completed')    AS quiz_completions,
        COUNT(*) FILTER (WHERE i.interaction_type = 'exhibit_bookmarked')AS bookmarks
      FROM interactions i
      LEFT JOIN exhibits e ON e.id = i.exhibit_id
      WHERE i.museum_id = $1 AND i.created_at BETWEEN $2 AND $3 AND i.exhibit_id IS NOT NULL
      GROUP BY i.exhibit_id, e.name
      ORDER BY total_interactions DESC
      LIMIT 20
    `, [museumId, q.from, q.to]);
  }

  private async getInteractionBreakdown(museumId: string, q: AnalyticsDashboardDto) {
    return this.dataSource.query(`
      SELECT interaction_type, COUNT(*) AS count
      FROM interactions
      WHERE museum_id = $1 AND created_at BETWEEN $2 AND $3
      GROUP BY interaction_type ORDER BY count DESC
    `, [museumId, q.from, q.to]);
  }

  private async getDeviceBreakdown(museumId: string, q: AnalyticsDashboardDto) {
    return this.dataSource.query(`
      SELECT device_os, COUNT(DISTINCT visit_id) AS visits
      FROM interactions
      WHERE museum_id = $1 AND created_at BETWEEN $2 AND $3 AND device_os IS NOT NULL
      GROUP BY device_os
    `, [museumId, q.from, q.to]);
  }

  private async getHourlyDistribution(museumId: string, q: AnalyticsDashboardDto) {
    return this.dataSource.query(`
      SELECT EXTRACT(HOUR FROM created_at AT TIME ZONE 'UTC') AS hour,
             COUNT(DISTINCT visit_id)                          AS visits
      FROM interactions
      WHERE museum_id = $1 AND created_at BETWEEN $2 AND $3
      GROUP BY hour ORDER BY hour
    `, [museumId, q.from, q.to]);
  }

  // ── Kinesis buffer flush ────────────────────────────────────
  private async flushBuffer() {
    if (this.buffer.length === 0) return;
    const batch = this.buffer.splice(0, 500);
    try {
      await this.kinesis.send(new PutRecordsCommand({ StreamName: this.streamName, Records: batch }));
    } catch (err) {
      this.logger.error('Kinesis flush failed', { err: (err as Error).message, batchSize: batch.length });
      this.buffer.unshift(...batch.slice(0, 50));
    }
  }

  onModuleDestroy() {
    clearInterval(this.flushTimer!);
    this.flushBuffer();
  }
}
