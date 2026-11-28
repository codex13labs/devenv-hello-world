import type { AppConfig } from '../../src/config/runtime.js';

export function testConfig(overrides: Partial<AppConfig> = {}): AppConfig {
  return {
    nodeEnv: 'test',
    host: '127.0.0.1',
    port: 3000,
    requestTimeoutMs: 1_000,
    database: {
      host: '127.0.0.1',
      port: 3306,
      name: 'devenv_hello',
      user: 'developer',
      password: 'test-only-password',
      connectionLimit: 5,
      connectTimeoutMs: 1_000,
      queryTimeoutMs: 1_000,
    },
    ...overrides,
  };
}
