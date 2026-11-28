import fastifyStatic from '@fastify/static';
import Fastify, { LogController, type FastifyInstance } from 'fastify';
import { resolve } from 'node:path';

import { loadConfig, type AppConfig } from './config/runtime.js';
import { MysqlDatabaseService, type DatabaseService } from './database/service.js';
import { counterRoutes } from './routes/counter.js';
import { healthRoutes } from './routes/health.js';
import { helloRoutes } from './routes/hello.js';

export interface BuildAppOptions {
  readonly config?: AppConfig;
  readonly database?: DatabaseService;
  readonly logger?: boolean;
}

export async function buildApp(
  options: BuildAppOptions = {},
): Promise<FastifyInstance> {
  const config = options.config ?? loadConfig();
  const database = options.database ?? new MysqlDatabaseService(config.database);
  const app = Fastify({
    logger: options.logger ?? config.nodeEnv !== 'test',
    requestTimeout: config.requestTimeoutMs,
    connectionTimeout: config.requestTimeoutMs,
    logController: new LogController({
      disableRequestLogging: config.nodeEnv === 'test',
    }),
  });

  app.addHook('onRequest', async (_request, reply) => {
    void reply
      .header(
        'Content-Security-Policy',
        "default-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
      )
      .header('Referrer-Policy', 'no-referrer')
      .header('X-Content-Type-Options', 'nosniff')
      .header('X-Frame-Options', 'DENY');
  });
  app.addHook('onClose', async () => database.close());

  await app.register(fastifyStatic, {
    root: resolve(import.meta.dirname, '../public'),
    index: ['index.html'],
    wildcard: false,
  });
  await app.register(helloRoutes, { config });
  await app.register(healthRoutes, { database });
  await app.register(counterRoutes, { database });

  try {
    await database.initialize();
  } catch {
    app.log.warn('Database initialization is deferred; readiness remains unavailable');
  }

  return app;
}
