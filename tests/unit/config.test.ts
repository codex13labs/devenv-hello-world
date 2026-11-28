import { describe, expect, it } from 'vitest';

import { ConfigurationError, loadConfig } from '../../src/config/runtime.js';

describe('loadConfig', () => {
  it('provides safe development defaults', () => {
    const config = loadConfig({});

    expect(config).toMatchObject({
      nodeEnv: 'development',
      host: '0.0.0.0',
      port: 3000,
      database: {
        host: 'db',
        port: 3306,
        name: 'devenv_hello',
      },
    });
  });

  it('parses bounded numeric environment values', () => {
    const config = loadConfig({
      APP_PORT: '4312',
      APP_REQUEST_TIMEOUT_MS: '750',
      DATABASE_CONNECTION_LIMIT: '4',
    });

    expect(config.port).toBe(4312);
    expect(config.requestTimeoutMs).toBe(750);
    expect(config.database.connectionLimit).toBe(4);
  });

  it('reports field names without echoing sensitive values', () => {
    const secret = 'do-not-echo-this-value';

    expect.assertions(3);
    try {
      loadConfig({ APP_PORT: 'not-a-port', DATABASE_PASSWORD: secret });
    } catch (error: unknown) {
      expect(error).toBeInstanceOf(ConfigurationError);
      expect(String(error)).toContain('APP_PORT');
      expect(String(error)).not.toContain(secret);
    }
  });
});
