# Diagnostic report format

Each context writes a private-permission JSON file under ignored `dist/doctor/`:

```text
host.json
container.json
application.json
workflow-host.json
workflow-container.json
summary.json
report.md
```

The JSON contract is
`scripts/doctor/schemas/report.schema.json` (`schemaVersion` `1.0.0`). Fields:

- `toolVersion`, random `runId`, UTC `timestamp`, and exact `repoRevision`;
- `context`, `profile`, and observed engine label (or `null`);
- ordered check records containing stable `id`, `status`, `required`, sanitized
  `evidence`, actionable `remediation`, and bounded `durationMs`;
- status counts and the invocation `exitCode`.

Example (values shortened):

```json
{
  "schemaVersion": "1.0.0",
  "toolVersion": "0.1.0",
  "runId": "7f3b...",
  "timestamp": "2026-11-28T15:00:00.000Z",
  "repoRevision": "0123456789abcdef0123456789abcdef01234567",
  "context": "application",
  "profile": "application",
  "engine": null,
  "checks": [
    {
      "id": "APP-001",
      "status": "PASS",
      "required": true,
      "evidence": "Application answered with HTTP 200",
      "remediation": "Start the application...",
      "durationMs": 12
    }
  ],
  "summary": {
    "total": 1,
    "PASS": 1,
    "FAIL": 0,
    "WARN": 0,
    "SKIP": 0,
    "MANUAL": 0,
    "N/A": 0,
    "ERROR": 0
  },
  "exitCode": 0
}
```

The merge command accepts only the current schema/tool version, selects the
newest report per context for the current Git revision, and lists missing,
stale, or malformed files. It never silently mixes revisions. Context profiles
differ by design (`wsl-linux`, `container`, `application`, `workflow`).

## Sanitization boundary

Reports replace email addresses, home-user path components, URL userinfo,
common credential assignments, and GitHub token-like values. Checks record
bounded conclusions rather than raw command output. Doctor never emits a full
environment, Git configuration, SSH public-key comments, raw authentication
banner, `.env` file, or private key.

Sanitization reduces accidental disclosure; it does not make arbitrary user
input safe. Review `report.md` before sharing it and use the private security
channel for vulnerability evidence.
