import {
  createPool,
  type Pool,
  type PoolConnection,
  type ResultSetHeader,
  type RowDataPacket,
} from 'mysql2/promise';

import type { AppConfig } from '../config/runtime.js';

const DEMO_COUNTER_NAME = 'demo';

interface CounterRow extends RowDataPacket {
  readonly value: number;
}

interface LastInsertIdRow extends RowDataPacket {
  readonly value: number;
}

export type ReadinessResult =
  | { readonly ready: true }
  | {
      readonly ready: false;
      readonly reason: 'database_unavailable' | 'schema_unavailable';
    };

export interface DatabaseService {
  initialize(): Promise<void>;
  checkReadiness(): Promise<ReadinessResult>;
  getCounter(): Promise<number>;
  incrementCounter(): Promise<number>;
  verifyTransactionalWrite(probeName: string): Promise<boolean>;
  close(): Promise<void>;
}

export class MysqlDatabaseService implements DatabaseService {
  readonly #pool: Pool;
  readonly #queryTimeoutMs: number;

  public constructor(config: AppConfig['database']) {
    this.#queryTimeoutMs = config.queryTimeoutMs;
    this.#pool = createPool({
      host: config.host,
      port: config.port,
      database: config.name,
      user: config.user,
      password: config.password,
      connectionLimit: config.connectionLimit,
      connectTimeout: config.connectTimeoutMs,
      enableKeepAlive: true,
      keepAliveInitialDelay: 0,
      decimalNumbers: true,
    });
  }

  public async initialize(): Promise<void> {
    await this.#pool.query({
      sql: `
        CREATE TABLE IF NOT EXISTS counters (
          name VARCHAR(64) NOT NULL PRIMARY KEY,
          value BIGINT UNSIGNED NOT NULL DEFAULT 0,
          updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
            ON UPDATE CURRENT_TIMESTAMP,
          CONSTRAINT counters_value_nonnegative CHECK (value >= 0)
        ) ENGINE = InnoDB
      `,
      timeout: this.#queryTimeoutMs,
    });
    await this.#pool.execute(
      {
        sql: 'INSERT IGNORE INTO counters (name, value) VALUES (?, ?)',
        timeout: this.#queryTimeoutMs,
      },
      [DEMO_COUNTER_NAME, 0],
    );
  }

  public async checkReadiness(): Promise<ReadinessResult> {
    try {
      await this.#pool.query({ sql: 'SELECT 1', timeout: this.#queryTimeoutMs });
    } catch {
      return { ready: false, reason: 'database_unavailable' };
    }

    try {
      const [rows] = await this.#pool.execute<CounterRow[]>(
        {
          sql: 'SELECT value FROM counters WHERE name = ? LIMIT 1',
          timeout: this.#queryTimeoutMs,
        },
        [DEMO_COUNTER_NAME],
      );
      return rows.length === 1
        ? { ready: true }
        : { ready: false, reason: 'schema_unavailable' };
    } catch {
      return { ready: false, reason: 'schema_unavailable' };
    }
  }

  public async getCounter(): Promise<number> {
    const [rows] = await this.#pool.execute<CounterRow[]>(
      {
        sql: 'SELECT value FROM counters WHERE name = ? LIMIT 1',
        timeout: this.#queryTimeoutMs,
      },
      [DEMO_COUNTER_NAME],
    );
    const row = rows[0];
    if (row === undefined) throw new Error('Demo counter is not initialized');
    return row.value;
  }

  public async incrementCounter(): Promise<number> {
    return this.#withConnection(async (connection) => {
      const [result] = await connection.execute<ResultSetHeader>(
        {
          sql: 'UPDATE counters SET value = LAST_INSERT_ID(value + 1) WHERE name = ?',
          timeout: this.#queryTimeoutMs,
        },
        [DEMO_COUNTER_NAME],
      );
      if (result.affectedRows !== 1) throw new Error('Demo counter is not initialized');

      const [rows] = await connection.query<LastInsertIdRow[]>({
        sql: 'SELECT LAST_INSERT_ID() AS value',
        timeout: this.#queryTimeoutMs,
      });
      const row = rows[0];
      if (row === undefined)
        throw new Error('Counter increment did not return a value');
      return row.value;
    });
  }

  public async verifyTransactionalWrite(probeName: string): Promise<boolean> {
    if (!/^doctor-[a-f0-9-]{8,64}$/.test(probeName)) {
      throw new Error('Invalid diagnostic probe identifier');
    }

    return this.#withConnection(async (connection) => {
      await connection.beginTransaction();
      try {
        await connection.execute(
          {
            sql: 'INSERT INTO counters (name, value) VALUES (?, ?)',
            timeout: this.#queryTimeoutMs,
          },
          [probeName, 0],
        );
        await connection.execute(
          {
            sql: 'UPDATE counters SET value = value + 1 WHERE name = ?',
            timeout: this.#queryTimeoutMs,
          },
          [probeName],
        );
        const [rows] = await connection.execute<CounterRow[]>(
          {
            sql: 'SELECT value FROM counters WHERE name = ? LIMIT 1',
            timeout: this.#queryTimeoutMs,
          },
          [probeName],
        );
        return rows[0]?.value === 1;
      } finally {
        await connection.rollback();
      }
    });
  }

  public async close(): Promise<void> {
    await this.#pool.end();
  }

  async #withConnection<T>(
    operation: (connection: PoolConnection) => Promise<T>,
  ): Promise<T> {
    const connection = await this.#pool.getConnection();
    try {
      return await operation(connection);
    } finally {
      connection.release();
    }
  }
}
