import { join } from 'node:path';
import { DataSource } from 'typeorm';
import { envSchema } from '../config/env.js';
import { databaseOptions } from './database.options.js';

const src = join(import.meta.dirname, '..');

/** Только для команд миграций. Само приложение этот файл не использует. */
export default new DataSource({
  ...databaseOptions(envSchema.parse(process.env)),
  entities: [join(src, '**/*.entity.js')],
  migrations: [join(src, 'database/migrations/*.js')],
});
