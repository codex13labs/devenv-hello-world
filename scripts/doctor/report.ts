import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdir, readdir, readFile, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { Ajv2020, type AnySchema } from 'ajv/dist/2020.js';

import {
  DOCTOR_VERSION,
  REPORT_SCHEMA_VERSION,
  REPOSITORY_ROOT,
  buildDoctorSummary,
  validateDoctorReportSemantics,
  type Catalog,
  type DoctorContext,
  type DoctorReport,
} from './lib/report.js';

const reportDirectory = resolve(
  process.env.DOCTOR_REPORT_DIRECTORY ?? resolve(REPOSITORY_ROOT, 'dist/doctor'),
);
const expectedContexts: readonly DoctorContext[] = [
  'host',
  'container',
  'application',
  'workflow',
];

async function main(): Promise<number> {
  await mkdir(reportDirectory, { recursive: true });
  const revision = execFileSync('git', ['rev-parse', 'HEAD'], {
    cwd: REPOSITORY_ROOT,
    encoding: 'utf8',
  }).trim();
  const schema = JSON.parse(
    await readFile(
      resolve(REPOSITORY_ROOT, 'scripts/doctor/schemas/report.schema.json'),
      'utf8',
    ),
  ) as AnySchema;
  const catalog = JSON.parse(
    await readFile(
      resolve(REPOSITORY_ROOT, 'scripts/doctor/catalog/checks.json'),
      'utf8',
    ),
  ) as Catalog;
  const ajv = new Ajv2020({ strict: false });
  ajv.addFormat('date-time', true);
  const validateSchema = ajv.compile(schema);
  const files = (await readdir(reportDirectory)).filter(
    (name) => name.endsWith('.json') && name !== 'summary.json',
  );
  const reports: DoctorReport[] = [];
  const rejected: string[] = [];
  const stale: string[] = [];

  for (const file of files) {
    try {
      const parsed: unknown = JSON.parse(
        await readFile(resolve(reportDirectory, file), 'utf8'),
      );
      if (!validateSchema(parsed)) {
        rejected.push(`${file}: schema validation failed`);
        continue;
      }
      const report = parsed as DoctorReport;
      if (report.repoRevision !== revision) {
        stale.push(`${file}:${report.repoRevision ?? 'unknown'}`);
        continue;
      }
      const semanticErrors = validateDoctorReportSemantics(report, catalog, revision);
      if (semanticErrors.length > 0) {
        rejected.push(`${file}: ${semanticErrors.join('; ')}`);
        continue;
      }
      reports.push(report);
    } catch {
      rejected.push(`${file}: malformed JSON`);
    }
  }

  const selected = new Map<DoctorContext, DoctorReport>();
  const superseded: string[] = [];
  const profilesByContext = new Map<DoctorContext, string>();
  for (const report of reports.sort((left, right) =>
    right.timestamp.localeCompare(left.timestamp),
  )) {
    const selectedProfile = profilesByContext.get(report.context);
    if (selectedProfile !== undefined && selectedProfile !== report.profile) {
      rejected.push(
        `${report.context}: incompatible profiles ${selectedProfile} and ${report.profile}`,
      );
      selected.delete(report.context);
      continue;
    }
    profilesByContext.set(report.context, report.profile);
    if (!selected.has(report.context)) selected.set(report.context, report);
    else superseded.push(`${report.context}:${report.runId}`);
  }
  const missing = expectedContexts.filter((context) => !selected.has(context));
  const checks = [...selected.values()].flatMap((report) => report.checks);
  const duplicateIdentifiers = checks
    .map((check) => check.id)
    .filter((id, index, identifiers) => identifiers.indexOf(id) !== index);
  if (duplicateIdentifiers.length > 0)
    rejected.push(
      `combined evidence repeats identifiers: ${[...new Set(duplicateIdentifiers)].join(', ')}`,
    );
  const sourceFailure = [...selected.values()].some((report) => report.exitCode !== 0);
  const exitCode =
    missing.length > 0 || rejected.length > 0 ? 2 : sourceFailure ? 1 : 0;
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
    summary: buildDoctorSummary(checks),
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
    `- Superseded same-profile reports: ${superseded.join(', ') || 'none'}`,
    `- Rejected incompatible reports: ${rejected.join(', ') || 'none'}`,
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
    `Merged ${selected.size} context(s); missing=${missing.length} stale=${stale.length} superseded=${superseded.length} rejected=${rejected.length}; exit ${exitCode}\n`,
  );
  return exitCode;
}

process.exitCode = await main();
