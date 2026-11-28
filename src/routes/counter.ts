import type { FastifyPluginAsync, FastifyReply } from 'fastify';

import type { DatabaseService } from '../database/service.js';

interface CounterRoutesOptions {
  readonly database: DatabaseService;
}

const successSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['counter'],
  properties: {
    counter: { type: 'integer', minimum: 0 },
  },
} as const;

const errorSchema = {
  type: 'object',
  additionalProperties: false,
  required: ['error'],
  properties: {
    error: {
      type: 'object',
      additionalProperties: false,
      required: ['code', 'message'],
      properties: {
        code: { const: 'DATABASE_UNAVAILABLE' },
        message: { type: 'string' },
      },
    },
  },
} as const;

function databaseUnavailable(reply: FastifyReply): FastifyReply {
  return reply.code(503).send({
    error: {
      code: 'DATABASE_UNAVAILABLE',
      message: 'The counter is temporarily unavailable.',
    },
  });
}

export const counterRoutes: FastifyPluginAsync<CounterRoutesOptions> = (
  app,
  options,
) => {
  app.get(
    '/api/counter',
    {
      schema: { response: { 200: successSchema, 503: errorSchema } },
    },
    async (_request, reply) => {
      try {
        return { counter: await options.database.getCounter() };
      } catch {
        return databaseUnavailable(reply);
      }
    },
  );

  app.post(
    '/api/counter/increment',
    {
      schema: { response: { 200: successSchema, 503: errorSchema } },
    },
    async (_request, reply) => {
      try {
        return { counter: await options.database.incrementCounter() };
      } catch {
        return databaseUnavailable(reply);
      }
    },
  );

  return Promise.resolve();
};
