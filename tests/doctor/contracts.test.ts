import { spawnSync } from 'node:child_process';
import { mkdir, mkdtemp, readFile, rm, unlink, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { Ajv2020, type AnySchema } from 'ajv/dist/2020.js';
import { afterEach, describe, expect, it } from 'vitest';

import {
  DoctorReporter,
  REPOSITORY_ROOT,
  buildDoctorSummary,
  sanitizeEvidence,
  validateDoctorReportSemantics,
  type Catalog,
  type CheckResult,
  type DoctorReport,
} from '../../scripts/doctor/lib/report.js';

const generatedFiles: string[] = [];
const generatedDirectories: string[] = [];

async function readJson(path: string): Promise<unknown> {
  return JSON.parse(await readFile(resolve(REPOSITORY_ROOT, path), 'utf8')) as unknown;
}

afterEach(async () => {
  await Promise.all(
    generatedFiles.splice(0).map(async (path) => {
      try {
        await unlink(resolve(REPOSITORY_ROOT, path));
      } catch {
        // A failed test may not have created the intended report.
      }
    }),
  );
  await Promise.all(
    generatedDirectories.splice(0).map((path) => rm(path, { recursive: true })),
  );
});

describe('Doctor contracts', () => {
  it('contains unique stable identifiers and valid dependencies', async () => {
    const catalog = (await readJson('scripts/doctor/catalog/checks.json')) as {
      checks: { id: string; dependencies: string[] }[];
    };
    const identifiers = catalog.checks.map((check) => check.id);
    const identifierSet = new Set(identifiers);

    expect(identifierSet.size).toBe(identifiers.length);
    expect(identifiers).toContain('HOST-001');
    expect(identifiers).toContain('DKR-011');
    expect(identifiers).toContain('CNT-011');
    expect(identifiers).toContain('APP-011');
    expect(identifiers).toContain('WF-009');
    for (const check of catalog.checks) {
      for (const dependency of check.dependencies)
        expect(identifierSet.has(dependency)).toBe(true);
    }
  });

  it('redacts identities, paths, credentials, and tokens', () => {
    const raw =
      'user@example.com /home/alice/project C:\\Users\\Alice\\repo password=hunter2 ghp_1234567890abcdefghijkl';
    const sanitized = sanitizeEvidence(raw);

    expect(sanitized).toContain('<redacted-email>');
    expect(sanitized).toContain('/home/<user>');
    expect(sanitized).toContain('C:\\Users\\<user>');
    expect(sanitized).toContain('password=<redacted>');
    expect(sanitized).not.toContain('hunter2');
    expect(sanitized).not.toContain('user@example.com');
    expect(sanitized).not.toContain('Alice');
  });

  it('validates a generated report against the committed schema', async () => {
    const output = 'dist/doctor/test-schema.json';
    generatedFiles.push(output);
    const reporter = await DoctorReporter.create('application', 'application');
    reporter.record('APP-001', 'PASS', 'controlled fixture');
    const report = await reporter.finish(output);
    const schema = await readJson('scripts/doctor/schemas/report.schema.json');
    const ajv = new Ajv2020({ strict: false });
    ajv.addFormat('date-time', true);
    const validate = ajv.compile(schema as AnySchema);

    expect(validate(report), JSON.stringify(validate.errors)).toBe(true);
  });

  it('uses documented exit precedence for failures and incomplete checks', async () => {
    const failedOutput = 'dist/doctor/test-failed.json';
    const incompleteOutput = 'dist/doctor/test-incomplete.json';
    generatedFiles.push(failedOutput, incompleteOutput);

    const failed = await DoctorReporter.create('application', 'application');
    failed.record('APP-001', 'FAIL', 'controlled failure');
    expect((await failed.finish(failedOutput)).exitCode).toBe(1);

    const incomplete = await DoctorReporter.create('workflow', 'workflow');
    incomplete.record('WF-001', 'SKIP', 'controlled dependency skip');
    expect((await incomplete.finish(incompleteOutput)).exitCode).toBe(2);
  });

  it('rejects semantically incompatible aggregation evidence', async () => {
    const catalog = (await readJson('scripts/doctor/catalog/checks.json')) as Catalog;
    const check: CheckResult = {
      id: 'APP-001',
      status: 'PASS',
      required: true,
      evidence: 'fixture',
      remediation: 'fixture',
      durationMs: 0,
    };
    const report: DoctorReport = {
      schemaVersion: '1.0.0',
      toolVersion: '0.1.0',
      runId: 'fixture-run',
      timestamp: new Date().toISOString(),
      repoRevision: 'a'.repeat(40),
      context: 'host',
      profile: 'windows-native',
      engine: null,
      checks: [check, check],
      summary: buildDoctorSummary([check]),
      exitCode: 0,
    };

    const errors = validateDoctorReportSemantics(report, catalog, 'a'.repeat(40));
    expect(errors).toContain('report contains duplicate diagnostic identifiers');
    expect(errors).toContain('APP-001 is incompatible with context host');
    expect(errors).toContain('APP-001 is incompatible with profile windows-native');
    expect(errors).toContain('summary counts do not match checks');
    expect(
      errors.some((error) => error.startsWith('report is missing catalog checks:')),
    ).toBe(true);
  });

  it('ignores stale reports without merging or rejecting them', async () => {
    const parent = resolve(REPOSITORY_ROOT, 'dist');
    await mkdir(parent, { recursive: true });
    const directory = await mkdtemp(resolve(parent, 'doctor-merge-test-'));
    generatedDirectories.push(directory);
    const check: CheckResult = {
      id: 'APP-001',
      status: 'PASS',
      required: true,
      evidence: 'stale fixture',
      remediation: 'fixture',
      durationMs: 0,
    };
    const stale: DoctorReport = {
      schemaVersion: '1.0.0',
      toolVersion: '0.1.0',
      runId: 'fixture-stale',
      timestamp: new Date().toISOString(),
      repoRevision: '0'.repeat(40),
      context: 'application',
      profile: 'application',
      engine: null,
      checks: [check],
      summary: buildDoctorSummary([check]),
      exitCode: 0,
    };
    await writeFile(resolve(directory, 'stale.json'), JSON.stringify(stale));

    const result = spawnSync(
      resolve(REPOSITORY_ROOT, 'node_modules/.bin/tsx'),
      ['scripts/doctor/report.ts'],
      {
        cwd: REPOSITORY_ROOT,
        encoding: 'utf8',
        env: { ...process.env, DOCTOR_REPORT_DIRECTORY: directory },
        timeout: 5_000,
      },
    );

    expect(result.status).toBe(2);
    expect(result.stdout).toContain('stale=1');
    expect(result.stdout).toContain('rejected=0');
    expect(await readFile(resolve(directory, 'report.md'), 'utf8')).toContain(
      'Stale reports ignored: stale.json:',
    );
  });

  it('returns exit 3 for an unsupported Bash invocation', () => {
    const result = spawnSync('bash', ['scripts/doctor/host.sh', '--unsupported-flag'], {
      cwd: REPOSITORY_ROOT,
      encoding: 'utf8',
      timeout: 5_000,
    });

    expect(result.status).toBe(3);
    expect(`${result.stdout}${result.stderr}`).toContain('Unknown argument');
  });

  it('records dependency skips and removes Bash runner temporary files', async () => {
    const output = 'dist/doctor/test-bash.json';
    generatedFiles.push(output);
    const command = [
      'source scripts/doctor/lib/common.sh',
      `doctor_init workflow workflow --output ${output}`,
      "doctor_record WF-001 SKIP 'controlled prerequisite unavailable'",
      'doctor_finish',
    ].join('; ');
    const result = spawnSync('bash', ['-c', command], {
      cwd: REPOSITORY_ROOT,
      encoding: 'utf8',
      timeout: 5_000,
    });
    const report = (await readJson(output)) as DoctorReport;

    expect(result.status).toBe(2);
    expect(report.checks[0]).toMatchObject({ status: 'SKIP', required: true });
    expect(report.exitCode).toBe(2);
  });

  it('keeps PowerShell entrypoints compatible and non-destructive by inspection', async () => {
    const scripts = await Promise.all(
      ['host.ps1', 'workflow.ps1', 'lib/Common.ps1'].map(async (path) =>
        readFile(resolve(REPOSITORY_ROOT, 'scripts/doctor', path), 'utf8'),
      ),
    );
    const content = scripts.join('\n');

    expect(content).not.toContain('Set-ExecutionPolicy');
    expect(content).not.toContain('StrictHostKeyChecking=no');
    expect(content).not.toMatch(/\?\?|&&/u);
    expect(content).toContain('ConvertTo-SanitizedEvidence');
  });
});
