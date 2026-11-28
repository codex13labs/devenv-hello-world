import { z } from 'zod';

const integerFromEnvironment = (minimum: number, maximum: number, fallback: number) =>
  z.preprocess(
    (value) => (value === undefined || value === '' ? fallback : Number(value)),
    z.number().int().min(minimum).max(maximum),
  );

const runtimeSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  APP_HOST: z.string().min(1).default('0.0.0.0'),
  APP_PORT: integerFromEnvironment(1, 65_535, 3000),
  APP_REQUEST_TIMEOUT_MS: integerFromEnvironment(250, 30_000, 5_000),
  DATABASE_HOST: z.string().min(1).default('db'),
  DATABASE_PORT: integerFromEnvironment(1, 65_535, 3306),
  DATABASE_NAME: z
    .string()
    .regex(/^[A-Za-z0-9_]+$/)
    .default('devenv_hello'),
  DATABASE_USER: z.string().min(1).default('developer'),
  DATABASE_PASSWORD: z.string().min(1).default('demo-only-change-me'),
  DATABASE_CONNECTION_LIMIT: integerFromEnvironment(1, 20, 10),
  DATABASE_CONNECT_TIMEOUT_MS: integerFromEnvironment(250, 30_000, 3_000),
  DATABASE_QUERY_TIMEOUT_MS: integerFromEnvironment(250, 30_000, 3_000),
});

export interface AppConfig {
  readonly nodeEnv: 'development' | 'test' | 'production';
  readonly host: string;
  readonly port: number;
  readonly requestTimeoutMs: number;
  readonly database: {
    readonly host: string;
    readonly port: number;
    readonly name: string;
    readonly user: string;
    readonly password: string;
    readonly connectionLimit: number;
    readonly connectTimeoutMs: number;
    readonly queryTimeoutMs: number;
  };
}

export class ConfigurationError extends Error {
  public constructor(public readonly fields: readonly string[]) {
    super(`Invalid runtime configuration: ${fields.join(', ')}`);
    this.name = 'ConfigurationError';
  }
}

export function loadConfig(environment: NodeJS.ProcessEnv = process.env): AppConfig {
  const result = runtimeSchema.safeParse(environment);

  if (!result.success) {
    const fields = [
      ...new Set(
        result.error.issues.map((issue) => issue.path.join('.') || 'environment'),
      ),
    ].sort();
    throw new ConfigurationError(fields);
  }

  const values = result.data;
  return {
    nodeEnv: values.NODE_ENV,
    host: values.APP_HOST,
    port: values.APP_PORT,
    requestTimeoutMs: values.APP_REQUEST_TIMEOUT_MS,
    database: {
      host: values.DATABASE_HOST,
      port: values.DATABASE_PORT,
      name: values.DATABASE_NAME,
      user: values.DATABASE_USER,
      password: values.DATABASE_PASSWORD,
      connectionLimit: values.DATABASE_CONNECTION_LIMIT,
      connectTimeoutMs: values.DATABASE_CONNECT_TIMEOUT_MS,
      queryTimeoutMs: values.DATABASE_QUERY_TIMEOUT_MS,
    },
  };
}
