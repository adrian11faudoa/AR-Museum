import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import * as request from 'supertest';
import { AppModule } from '../src/app.module';

describe('AR Museum API (e2e)', () => {
  let app: INestApplication;

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.useGlobalPipes(new ValidationPipe({ whitelist: true, transform: true }));
    app.setGlobalPrefix('api');
    app.enableVersioning();
    await app.init();
  });

  afterAll(async () => { await app.close(); });

  it('GET /health returns 200', () =>
    request(app.getHttpServer()).get('/health').expect(200));

  it('GET /health/live returns alive', () =>
    request(app.getHttpServer()).get('/health/live').expect(200)
      .expect((res) => expect(res.body.status).toBe('alive')));

  it('GET /api/v1/museums returns list', () =>
    request(app.getHttpServer()).get('/api/v1/museums').expect(200));

  it('GET /api/v1/exhibits without auth returns 401', () =>
    request(app.getHttpServer())
      .get('/api/v1/exhibits')
      .set('X-Museum-ID', 'test-museum-id')
      .expect(401));
});
