import Fastify, { type FastifyInstance } from 'fastify';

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
    disableRequestLogging: config.nodeEnv === 'test',
  });

  app.addHook('onClose', async () => database.close());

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
