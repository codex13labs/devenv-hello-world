import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';

export const DOCTOR_VERSION = '0.1.0';
export const REPORT_SCHEMA_VERSION = '1.0.0';
export const REPOSITORY_ROOT = resolve(import.meta.dirname, '../../..');

export type DoctorStatus =
  'PASS' | 'FAIL' | 'WARN' | 'SKIP' | 'MANUAL' | 'N/A' | 'ERROR';
export type DoctorContext =
  'host' | 'container' | 'application' | 'workflow' | 'summary';

export interface CatalogCheck {
  readonly id: string;
  readonly required: boolean;
  readonly remediation: string;
  readonly contexts: readonly DoctorContext[];
  readonly profiles: readonly string[];
}

export interface Catalog {
  readonly checks: readonly CatalogCheck[];
}

export interface CheckResult {
  readonly id: string;
  readonly status: DoctorStatus;
  readonly required: boolean;
  readonly evidence: string;
  readonly remediation: string;
  readonly durationMs: number;
}

export interface DoctorReport {
  readonly schemaVersion: '1.0.0';
  readonly toolVersion: string;
  readonly runId: string;
  readonly timestamp: string;
  readonly repoRevision: string | null;
  readonly context: DoctorContext;
  readonly profile: string;
  readonly engine: string | null;
  readonly checks: readonly CheckResult[];
  readonly summary: Record<'total' | DoctorStatus, number>;
  readonly exitCode: number;
}

const ALL_STATUSES: readonly DoctorStatus[] = [
  'PASS',
  'FAIL',
  'WARN',
  'SKIP',
  'MANUAL',
  'N/A',
  'ERROR',
];

export function buildDoctorSummary(
  checks: readonly CheckResult[],
): DoctorReport['summary'] {
  return Object.fromEntries([
    ['total', checks.length],
    ...ALL_STATUSES.map((status) => [
      status,
      checks.filter((check) => check.status === status).length,
    ]),
  ]) as DoctorReport['summary'];
}

function allowedExitCodes(checks: readonly CheckResult[]): readonly number[] {
  const incomplete = checks.some(
    (check) => check.required && ['ERROR', 'SKIP', 'MANUAL'].includes(check.status),
  );
  const failed = checks.some((check) => check.required && check.status === 'FAIL');
  const warned = checks.some((check) => check.status === 'WARN');
  return incomplete ? [2] : failed ? [1] : warned ? [0, 1] : [0];
}

export function validateDoctorReportSemantics(
  report: DoctorReport,
  catalog: Catalog,
  expectedRevision: string,
): readonly string[] {
  const errors: string[] = [];
  if (report.context === 'summary') errors.push('summary reports cannot be inputs');
  if (report.repoRevision !== expectedRevision)
    errors.push('repository revision does not match the current checkout');
  if (report.toolVersion !== DOCTOR_VERSION)
    errors.push('Doctor tool version is incompatible');

  const identifiers = report.checks.map((check) => check.id);
  if (new Set(identifiers).size !== identifiers.length)
    errors.push('report contains duplicate diagnostic identifiers');

  const catalogById = new Map(catalog.checks.map((check) => [check.id, check]));
  const expectedIdentifiers = catalog.checks
    .filter(
      (check) =>
        check.contexts.includes(report.context) &&
        check.profiles.includes(report.profile),
    )
    .map((check) => check.id);
  const missingIdentifiers = expectedIdentifiers.filter(
    (identifier) => !identifiers.includes(identifier),
  );
  if (missingIdentifiers.length > 0)
    errors.push(`report is missing catalog checks: ${missingIdentifiers.join(', ')}`);

  for (const check of report.checks) {
    const definition = catalogById.get(check.id);
    if (definition === undefined) {
      errors.push(`unknown diagnostic identifier ${check.id}`);
      continue;
    }
    if (!definition.contexts.includes(report.context))
      errors.push(`${check.id} is incompatible with context ${report.context}`);
    if (!definition.profiles.includes(report.profile))
      errors.push(`${check.id} is incompatible with profile ${report.profile}`);
    if (definition.required !== check.required)
      errors.push(`${check.id} required flag differs from the catalog`);
  }

  const calculatedSummary = buildDoctorSummary(report.checks);
  if (JSON.stringify(calculatedSummary) !== JSON.stringify(report.summary))
    errors.push('summary counts do not match checks');
  if (!allowedExitCodes(report.checks).includes(report.exitCode))
    errors.push('exit code does not match required check results');
  return errors;
}

function getRepositoryRevision(): string | null {
  try {
    return execFileSync('git', ['rev-parse', 'HEAD'], {
      cwd: REPOSITORY_ROOT,
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    }).trim();
  } catch {
    return null;
  }
}

export function sanitizeEvidence(value: string): string {
  return value
    .replaceAll(/(https?:\/\/)[^/@\s]+@/giu, '$1<redacted>@')
    .replaceAll(/[\w.%+-]+@[\w.-]+\.[a-z]{2,}/giu, '<redacted-email>')
    .replaceAll(/\/(?:home|Users)\/[^/\s]+/gu, (match) =>
      match.startsWith('/home') ? '/home/<user>' : '/Users/<user>',
    )
    .replaceAll(/[A-Z]:\\Users\\[^\\\s]+/giu, 'C:\\Users\\<user>')
    .replaceAll(
      /(token|password|secret|authorization)(\s*[=:]\s*)\S+/giu,
      '$1$2<redacted>',
    )
    .replaceAll(/(gh[pousr]_[A-Za-z0-9_]{8})[A-Za-z0-9_]+/gu, '$1<redacted>')
    .slice(0, 600);
}

export class DoctorReporter {
  readonly #catalog: Map<string, CatalogCheck>;
  readonly #results: CheckResult[] = [];

  private constructor(
    private readonly context: DoctorContext,
    private readonly profile: string,
    catalog: Catalog,
    private readonly strict: boolean,
  ) {
    this.#catalog = new Map(catalog.checks.map((check) => [check.id, check]));
  }

  public static async create(
    context: DoctorContext,
    profile: string,
    strict = false,
  ): Promise<DoctorReporter> {
    const content = await readFile(
      resolve(REPOSITORY_ROOT, 'scripts/doctor/catalog/checks.json'),
      'utf8',
    );
    return new DoctorReporter(context, profile, JSON.parse(content) as Catalog, strict);
  }

  public record(
    id: string,
    status: DoctorStatus,
    evidence: string,
    durationMs = 0,
  ): void {
    const catalogCheck = this.#catalog.get(id);
    if (catalogCheck === undefined)
      throw new Error(`Unknown diagnostic identifier: ${id}`);
    const result: CheckResult = {
      id,
      status,
      required: catalogCheck.required,
      evidence: sanitizeEvidence(evidence),
      remediation: catalogCheck.remediation,
      durationMs: Math.max(0, Math.round(durationMs)),
    };
    this.#results.push(result);
    process.stdout.write(`${id.padEnd(8)} ${status.padEnd(7)} ${result.evidence}\n`);
  }

  public get size(): number {
    return this.#results.length;
  }

  public async finish(output: string, printJson = false): Promise<DoctorReport> {
    const summary = buildDoctorSummary(this.#results);
    const incomplete = this.#results.some(
      (check) => check.required && ['ERROR', 'SKIP', 'MANUAL'].includes(check.status),
    );
    const failed = this.#results.some(
      (check) => check.required && check.status === 'FAIL',
    );
    const warned = this.#results.some((check) => check.status === 'WARN');
    const exitCode = incomplete ? 2 : failed || (this.strict && warned) ? 1 : 0;

    const report: DoctorReport = {
      schemaVersion: REPORT_SCHEMA_VERSION,
      toolVersion: DOCTOR_VERSION,
      runId: randomUUID(),
      timestamp: new Date().toISOString(),
      repoRevision: getRepositoryRevision(),
      context: this.context,
      profile: this.profile,
      engine: null,
      checks: this.#results,
      summary,
      exitCode,
    };
    const target = resolve(REPOSITORY_ROOT, output);
    const serialized = `${JSON.stringify(report, null, 2)}\n`;
    await mkdir(dirname(target), { recursive: true });
    await writeFile(target, serialized, { encoding: 'utf8', mode: 0o600 });
    process.stdout.write(`Report: ${output} (exit ${exitCode})\n`);
    if (printJson) process.stdout.write(serialized);
    return report;
  }
}

export async function withDuration<T>(operation: () => Promise<T>): Promise<{
  readonly value: T;
  readonly durationMs: number;
}> {
  const started = performance.now();
  const value = await operation();
  return { value, durationMs: performance.now() - started };
}
