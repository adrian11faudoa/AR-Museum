import { registerAs } from '@nestjs/config';

export default registerAs('database', () => ({
  url:         process.env.DATABASE_URL,
  redisHost:   process.env.REDIS_HOST || 'localhost',
  redisPort:   parseInt(process.env.REDIS_PORT || '6379', 10),
  redisAuth:   process.env.REDIS_AUTH_TOKEN,
}));

export interface DatabaseConfig {
  url: string;
  redisHost: string;
  redisPort: number;
  redisAuth?: string;
}
