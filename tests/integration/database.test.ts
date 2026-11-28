import type { FastifyInstance } from 'fastify';
import { randomUUID } from 'node:crypto';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';

import { buildApp } from '../../src/app.js';
import { loadConfig } from '../../src/config/runtime.js';
import { MysqlDatabaseService } from '../../src/database/service.js';

describe('MySQL integration', () => {
  const config = loadConfig({ ...process.env, NODE_ENV: 'test' });
  const database = new MysqlDatabaseService(config.database);
  let app: FastifyInstance;

  beforeAll(async () => {
    app = await buildApp({ config, database, logger: false });
  });

  afterAll(async () => {
    await app.close();
  });

  it('reports the initialized schema as ready', async () => {
    await expect(database.checkReadiness()).resolves.toEqual({ ready: true });
  });

  it('increments concurrently without losing updates', async () => {
    const before = await database.getCounter();
    const values = await Promise.all(
      Array.from({ length: 24 }, async () => database.incrementCounter()),
    );
    const after = await database.getCounter();

    expect(after).toBe(before + 24);
    expect(new Set(values).size).toBe(24);
  });

  it('verifies a write inside a rollback-only transaction', async () => {
    const probeName = `doctor-${randomUUID()}`;

    await expect(database.verifyTransactionalWrite(probeName)).resolves.toBe(true);
  });

  it('serves API contracts against the real database', async () => {
    const ready = await app.inject({ method: 'GET', url: '/api/health/ready' });
    const counter = await app.inject({ method: 'GET', url: '/api/counter' });
    const counterBody: unknown = JSON.parse(counter.body);

    expect(ready.statusCode).toBe(200);
    expect(counter.statusCode).toBe(200);
    expect(typeof (counterBody as { counter?: unknown }).counter).toBe('number');
  });
});
