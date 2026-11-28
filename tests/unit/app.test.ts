import type { FastifyInstance } from 'fastify';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { buildApp } from '../../src/app.js';
import { FakeDatabase } from '../helpers/fake-database.js';
import { testConfig } from '../helpers/config.js';

describe('application HTTP contract', () => {
  let app: FastifyInstance;
  let database: FakeDatabase;

  beforeEach(async () => {
    database = new FakeDatabase();
    app = await buildApp({ config: testConfig(), database, logger: false });
  });

  afterEach(async () => {
    await app.close();
  });

  it('serves the playground with defensive headers', async () => {
    const response = await app.inject({ method: 'GET', url: '/' });

    expect(response.statusCode).toBe(200);
    expect(response.headers['content-security-policy']).toContain("default-src 'self'");
    expect(response.body).toContain('Hello, Developer!');
  });

  it('returns the stable greeting and safe runtime contract', async () => {
    const hello = await app.inject({ method: 'GET', url: '/api/hello' });
    const info = await app.inject({ method: 'GET', url: '/api/info' });

    expect(hello.json()).toEqual({
      greeting: 'Hello, Developer!',
      service: 'devenv-hello-world',
    });
    expect(info.json()).toMatchObject({
      name: 'devenv-hello-world',
      version: '0.1.0',
      environment: 'test',
    });
    expect(info.body).not.toContain('test-only-password');
  });

  it('keeps liveness independent from database readiness', async () => {
    database.readiness = { ready: false, reason: 'database_unavailable' };

    const live = await app.inject({ method: 'GET', url: '/api/health/live' });
    const ready = await app.inject({ method: 'GET', url: '/api/health/ready' });

    expect(live.statusCode).toBe(200);
    expect(live.json()).toMatchObject({ status: 'alive' });
    expect(ready.statusCode).toBe(503);
    expect(ready.json()).toEqual({
      status: 'not_ready',
      database: 'unavailable',
      reason: 'database dependency is unavailable',
    });
  });

  it('reads and atomically delegates counter increments', async () => {
    database.counter = 7;

    const current = await app.inject({ method: 'GET', url: '/api/counter' });
    const incremented = await app.inject({
      method: 'POST',
      url: '/api/counter/increment',
    });

    expect(current.json()).toEqual({ counter: 7 });
    expect(incremented.json()).toEqual({ counter: 8 });
  });

  it('sanitizes database failures', async () => {
    database.failReads = true;
    database.failWrites = true;

    const current = await app.inject({ method: 'GET', url: '/api/counter' });
    const incremented = await app.inject({
      method: 'POST',
      url: '/api/counter/increment',
    });

    expect(current.statusCode).toBe(503);
    expect(incremented.statusCode).toBe(503);
    expect(current.body).not.toContain('controlled read failure');
    expect(incremented.body).not.toContain('controlled write failure');
  });
});
