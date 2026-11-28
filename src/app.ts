import Fastify, { type FastifyInstance } from 'fastify';

import { loadConfig, type AppConfig } from './config/runtime.js';
import { helloRoutes } from './routes/hello.js';

export interface BuildAppOptions {
  readonly config?: AppConfig;
  readonly logger?: boolean;
}

export async function buildApp(
  options: BuildAppOptions = {},
): Promise<FastifyInstance> {
  const config = options.config ?? loadConfig();
  const app = Fastify({
    logger: options.logger ?? config.nodeEnv !== 'test',
    requestTimeout: config.requestTimeoutMs,
    connectionTimeout: config.requestTimeoutMs,
    disableRequestLogging: config.nodeEnv === 'test',
  });

  await app.register(helloRoutes, { config });

  return app;
}
