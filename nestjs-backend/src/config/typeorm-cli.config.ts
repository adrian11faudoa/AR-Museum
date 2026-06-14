import { DataSource } from 'typeorm';
import * as dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });

export default new DataSource({
  type:        'postgres',
  url:          process.env.DATABASE_URL,
  entities:    ['src/**/*.entity.ts'],
  migrations:  ['src/migrations/*.ts'],
  ssl: process.env.NODE_ENV === 'production' ? { rejectUnauthorized: true } : false,
});
