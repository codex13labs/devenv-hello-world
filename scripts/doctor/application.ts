import { randomUUID } from 'node:crypto';

import { loadConfig } from '../../src/config/runtime.js';
import { MysqlDatabaseService } from '../../src/database/service.js';
import { DoctorReporter, withDuration } from './lib/report.js';

interface Options {
  strict: boolean;
  offline: boolean;
  printJson: boolean;
  output: string;
  url: string;
}

function parseArguments(arguments_: readonly string[]): Options {
  const options: Options = {
    strict: false,
    offline: false,
    printJson: false,
    output: 'dist/doctor/application.json',
    url: process.env.APP_URL ?? 'http://127.0.0.1:3000',
  };
  for (let index = 0; index < arguments_.length; index += 1) {
    const argument = arguments_[index];
    switch (argument) {
      case '--strict':
        options.strict = true;
        break;
      case '--offline':
        options.offline = true;
        break;
      case '--json':
        options.printJson = true;
        break;
      case '--output':
        options.output = arguments_[++index] ?? '';
        break;
      case '--url':
        options.url = arguments_[++index] ?? '';
        break;
      default:
        throw new Error(`Unknown or incomplete argument: ${argument ?? ''}`);
    }
  }
  if (
    options.output.startsWith('/') ||
    options.output.includes('..') ||
    options.output === ''
  ) {
    throw new Error('Output must be a project-relative path without ..');
  }
  const url = new URL(options.url);
  if (!['http:', 'https:'].includes(url.protocol))
    throw new Error('Application URL must use HTTP');
  options.url = url.href.replace(/\/$/u, '');
  return options;
}

async function fetchResponse(baseUrl: string, path: string): Promise<Response> {
  return fetch(`${baseUrl}${path}`, {
    headers: { accept: 'application/json' },
    signal: AbortSignal.timeout(4_000),
  });
}

async function jsonObject(response: Response): Promise<Record<string, unknown>> {
  const value: unknown = await response.json();
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new Error('Response is not a JSON object');
  }
  return value as Record<string, unknown>;
}

async function main(): Promise<number> {
  let options: Options;
  try {
    options = parseArguments(process.argv.slice(2));
  } catch (error: unknown) {
    process.stderr.write(
      `${error instanceof Error ? error.message : 'Bad invocation'}\n`,
    );
    return 3;
  }
  const reporter = await DoctorReporter.create(
    'application',
    'application',
    options.strict,
  );

  let live: Response | undefined;
  try {
    const timed = await withDuration(() =>
      fetchResponse(options.url, '/api/health/live'),
    );
    live = timed.value;
    reporter.record(
      'APP-001',
      live.ok ? 'PASS' : 'FAIL',
      `Application answered with HTTP ${live.status}`,
      timed.durationMs,
    );
  } catch {
    reporter.record('APP-001', 'FAIL', 'Application did not answer within 4 seconds');
  }

  try {
    const response = await fetchResponse(options.url, '/');
    const body = await response.text();
    reporter.record(
      'APP-002',
      response.ok && body.includes('Hello, Developer!') ? 'PASS' : 'FAIL',
      `Playground returned HTTP ${response.status} with expected heading=${body.includes('Hello, Developer!')}`,
    );
  } catch {
    reporter.record('APP-002', 'FAIL', 'Playground request failed');
  }

  try {
    const response = await fetchResponse(options.url, '/api/hello');
    const body = await jsonObject(response);
    reporter.record(
      'APP-003',
      response.ok && body.greeting === 'Hello, Developer!' ? 'PASS' : 'FAIL',
      `Greeting contract HTTP ${response.status}`,
    );
  } catch {
    reporter.record(
      'APP-003',
      'FAIL',
      'Greeting contract request or JSON parsing failed',
    );
  }

  try {
    const response = await fetchResponse(options.url, '/api/info');
    const body = await jsonObject(response);
    const valid =
      response.ok &&
      typeof body.version === 'string' &&
      typeof body.nodeVersion === 'string' &&
      typeof body.platform === 'string' &&
      !JSON.stringify(body).toLowerCase().includes('password');
    reporter.record(
      'APP-004',
      valid ? 'PASS' : 'FAIL',
      `Runtime information contract HTTP ${response.status}`,
    );
  } catch {
    reporter.record(
      'APP-004',
      'FAIL',
      'Runtime information request or contract parsing failed',
    );
  }

  if (live !== undefined) {
    try {
      const body = await jsonObject(live);
      reporter.record(
        'APP-005',
        live.ok && body.status === 'alive' ? 'PASS' : 'FAIL',
        `Liveness contract HTTP ${live.status}`,
      );
    } catch {
      reporter.record('APP-005', 'FAIL', 'Liveness body was malformed');
    }
  } else {
    reporter.record('APP-005', 'SKIP', 'Application availability prerequisite failed');
  }

  try {
    const response = await fetchResponse(options.url, '/api/health/ready');
    const body = await jsonObject(response);
    reporter.record(
      'APP-006',
      response.ok && body.status === 'ready' ? 'PASS' : 'FAIL',
      `Readiness contract HTTP ${response.status}`,
    );
  } catch {
    reporter.record('APP-006', 'FAIL', 'Readiness request or contract parsing failed');
  }

  let counterValid = false;
  try {
    const response = await fetchResponse(options.url, '/api/counter');
    const body = await jsonObject(response);
    counterValid =
      response.ok && Number.isSafeInteger(body.counter) && Number(body.counter) >= 0;
    reporter.record(
      'APP-007',
      counterValid ? 'PASS' : 'FAIL',
      `Counter read contract HTTP ${response.status}`,
    );
  } catch {
    reporter.record(
      'APP-007',
      'FAIL',
      'Counter read request or contract parsing failed',
    );
  }

  if (process.env.DATABASE_PASSWORD === undefined) {
    reporter.record(
      'APP-008',
      'SKIP',
      'Database credentials are intentionally unavailable in this context',
    );
  } else {
    const database = new MysqlDatabaseService(loadConfig().database);
    try {
      const verified = await database.verifyTransactionalWrite(
        `doctor-${randomUUID()}`,
      );
      reporter.record(
        'APP-008',
        verified ? 'PASS' : 'FAIL',
        'Rollback-only diagnostic write returned the expected value',
      );
    } catch {
      reporter.record('APP-008', 'FAIL', 'Rollback-only diagnostic write failed');
    } finally {
      await database.close();
    }
  }

  reporter.record(
    'APP-009',
    counterValid ? 'PASS' : 'FAIL',
    'Counter response uses a non-negative safe integer',
  );
  reporter.record(
    'APP-010',
    'MANUAL',
    'Dependency failure is not induced by non-destructive Doctor; use the isolated acceptance stack',
  );
  reporter.record(
    'APP-011',
    reporter.size === 10 ? 'PASS' : 'ERROR',
    `Recorded ${reporter.size} prerequisite application checks`,
  );

  const report = await reporter.finish(options.output, options.printJson);
  return report.exitCode;
}

process.exitCode = await main();
