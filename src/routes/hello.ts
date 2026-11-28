import type { FastifyPluginAsync } from 'fastify';

import type { AppConfig } from '../config/runtime.js';
import { APPLICATION_NAME, APPLICATION_VERSION } from '../version.js';

interface HelloRoutesOptions {
  readonly config: AppConfig;
}

export const helloRoutes: FastifyPluginAsync<HelloRoutesOptions> = (app, options) => {
  app.get(
    '/api/hello',
    {
      schema: {
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['greeting', 'service'],
            properties: {
              greeting: { type: 'string' },
              service: { type: 'string' },
            },
          },
        },
      },
    },
    () => ({
      greeting: 'Hello, Developer!',
      service: APPLICATION_NAME,
    }),
  );

  app.get(
    '/api/info',
    {
      schema: {
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: [
              'name',
              'version',
              'environment',
              'nodeVersion',
              'platform',
              'architecture',
              'uptimeSeconds',
            ],
            properties: {
              name: { type: 'string' },
              version: { type: 'string' },
              environment: { type: 'string' },
              nodeVersion: { type: 'string' },
              platform: { type: 'string' },
              architecture: { type: 'string' },
              uptimeSeconds: { type: 'integer', minimum: 0 },
            },
          },
        },
      },
    },
    () => ({
      name: APPLICATION_NAME,
      version: APPLICATION_VERSION,
      environment: options.config.nodeEnv,
      nodeVersion: process.version,
      platform: process.platform,
      architecture: process.arch,
      uptimeSeconds: Math.floor(process.uptime()),
    }),
  );

  return Promise.resolve();
};
