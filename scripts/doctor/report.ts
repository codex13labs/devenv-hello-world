import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdir, readdir, readFile, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';

import {
  DOCTOR_VERSION,
  REPORT_SCHEMA_VERSION,
  REPOSITORY_ROOT,
  type CheckResult,
  type DoctorContext,
  type DoctorReport,
  type DoctorStatus,
} from './lib/report.js';

const reportDirectory = resolve(REPOSITORY_ROOT, 'dist/doctor');
const expectedContexts: readonly DoctorContext[] = [
  'host',
  'container',
  'application',
  'workflow',
];

function isDoctorReport(value: unknown): value is DoctorReport {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) return false;
  const candidate = value as Partial<DoctorReport>;
  return (
    candidate.schemaVersion === REPORT_SCHEMA_VERSION &&
    candidate.toolVersion === DOCTOR_VERSION &&
    typeof candidate.context === 'string' &&
    Array.isArray(candidate.checks) &&
    typeof candidate.timestamp === 'string'
  );
}

function buildSummary(checks: readonly CheckResult[]): DoctorReport['summary'] {
  const statuses: readonly DoctorStatus[] = [
    'PASS',
    'FAIL',
    'WARN',
    'SKIP',
    'MANUAL',
    'N/A',
    'ERROR',
  ];
  return Object.fromEntries([
    ['total', checks.length],
    ...statuses.map((status) => [
      status,
      checks.filter((check) => check.status === status).length,
    ]),
  ]) as DoctorReport['summary'];
}

async function main(): Promise<number> {
  await mkdir(reportDirectory, { recursive: true });
  const revision = execFileSync('git', ['rev-parse', 'HEAD'], {
    cwd: REPOSITORY_ROOT,
    encoding: 'utf8',
  }).trim();
  const files = (await readdir(reportDirectory)).filter(
    (name) => name.endsWith('.json') && name !== 'summary.json',
  );
  const reports: DoctorReport[] = [];
  const malformed: string[] = [];

  for (const file of files) {
    try {
      const parsed: unknown = JSON.parse(
        await readFile(resolve(reportDirectory, file), 'utf8'),
      );
      if (isDoctorReport(parsed)) reports.push(parsed);
      else malformed.push(file);
    } catch {
      malformed.push(file);
    }
  }

  const selected = new Map<DoctorContext, DoctorReport>();
  const stale: string[] = [];
  for (const report of reports.sort((left, right) =>
    right.timestamp.localeCompare(left.timestamp),
  )) {
    if (report.repoRevision !== revision) {
      stale.push(`${report.context}:${report.repoRevision ?? 'unknown'}`);
      continue;
    }
    if (!selected.has(report.context)) selected.set(report.context, report);
  }
  const missing = expectedContexts.filter((context) => !selected.has(context));
  const checks = [...selected.values()].flatMap((report) => report.checks);
  const sourceFailure = [...selected.values()].some((report) => report.exitCode !== 0);
  const exitCode =
    missing.length > 0 || malformed.length > 0 ? 2 : sourceFailure ? 1 : 0;
  const summaryReport: DoctorReport = {
    schemaVersion: REPORT_SCHEMA_VERSION,
    toolVersion: DOCTOR_VERSION,
    runId: randomUUID(),
    timestamp: new Date().toISOString(),
    repoRevision: revision,
    context: 'summary',
    profile: 'merged-local',
    engine: null,
    checks,
    summary: buildSummary(checks),
    exitCode,
  };

  await writeFile(
    resolve(reportDirectory, 'summary.json'),
    `${JSON.stringify(summaryReport, null, 2)}\n`,
    { encoding: 'utf8', mode: 0o600 },
  );

  const lines = [
    '# DevEnv Doctor report',
    '',
    `- Revision: \`${revision}\``,
    `- Generated: ${summaryReport.timestamp}`,
    `- Automated readiness exit: ${exitCode}`,
    `- Included contexts: ${[...selected.keys()].join(', ') || 'none'}`,
    `- Missing contexts: ${missing.join(', ') || 'none'}`,
    `- Stale reports ignored: ${stale.join(', ') || 'none'}`,
    `- Malformed reports ignored: ${malformed.join(', ') || 'none'}`,
    '',
    '## Results',
    '',
    '| ID | Status | Required | Finding |',
    '| --- | --- | --- | --- |',
    ...checks.map(
      (check) =>
        `| ${check.id} | ${check.status} | ${check.required ? 'yes' : 'no'} | ${check.evidence.replaceAll('|', '\\|')} |`,
    ),
    '',
    '## Manual acceptance',
    '',
    'A `MANUAL` result is not a pass. VS Code GUI attachment, real agent forwarding,',
    'host port forwarding, Windows/WSL profile behavior, real push authorization, and',
    'GitHub Verified status remain separate acceptance evidence unless explicitly run.',
    '',
  ];
  await writeFile(resolve(reportDirectory, 'report.md'), lines.join('\n'), {
    encoding: 'utf8',
    mode: 0o600,
  });
  process.stdout.write(
    `Merged ${selected.size} context(s); missing=${missing.length} stale=${stale.length} malformed=${malformed.length}; exit ${exitCode}\n`,
  );
  return exitCode;
}

process.exitCode = await main();
