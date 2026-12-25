import type { DataSourceOptions } from 'typeorm';
import type { Env } from '../config/env.js';

type DatabaseEnv = Pick<
  Env,
  'DB_HOST' | 'DB_PORT' | 'DB_DATABASE' | 'DB_USERNAME' | 'DB_PASSWORD'
>;

/** Подключение к базе: одно и то же для приложения и для команд миграций. */
export function databaseOptions(env: DatabaseEnv) {
  return {
    type: 'postgres',
    host: env.DB_HOST,
    port: env.DB_PORT,
    database: env.DB_DATABASE,
    username: env.DB_USERNAME,
    password: env.DB_PASSWORD,
    // Схему меняют только миграции
    synchronize: false,
  } satisfies DataSourceOptions;
}
