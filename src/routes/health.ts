import type { FastifyPluginAsync } from 'fastify';

import type { DatabaseService } from '../database/service.js';
import { APPLICATION_NAME, APPLICATION_VERSION } from '../version.js';

interface HealthRoutesOptions {
  readonly database: DatabaseService;
}

export const healthRoutes: FastifyPluginAsync<HealthRoutesOptions> = (app, options) => {
  app.get(
    '/api/health/live',
    {
      schema: {
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['status', 'service', 'version'],
            properties: {
              status: { const: 'alive' },
              service: { type: 'string' },
              version: { type: 'string' },
            },
          },
        },
      },
    },
    () => ({
      status: 'alive',
      service: APPLICATION_NAME,
      version: APPLICATION_VERSION,
    }),
  );

  app.get(
    '/api/health/ready',
    {
      schema: {
        response: {
          200: {
            type: 'object',
            additionalProperties: false,
            required: ['status', 'database'],
            properties: {
              status: { const: 'ready' },
              database: { const: 'available' },
            },
          },
          503: {
            type: 'object',
            additionalProperties: false,
            required: ['status', 'database', 'reason'],
            properties: {
              status: { const: 'not_ready' },
              database: { const: 'unavailable' },
              reason: { type: 'string' },
            },
          },
        },
      },
    },
    async (_request, reply) => {
      const readiness = await options.database.checkReadiness();
      if (readiness.ready) return { status: 'ready', database: 'available' };

      return reply.code(503).send({
        status: 'not_ready',
        database: 'unavailable',
        reason: 'database dependency is unavailable',
      });
    },
  );

  return Promise.resolve();
};
