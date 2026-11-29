# E1.2 reference project acceptance audit

This audit records the starting point for the E1.2 hardening iteration. It is
evidence about revision `5b4ce11`, not a claim about later changes.

## Baseline

| Item                         | Observed state                                                |
| ---------------------------- | ------------------------------------------------------------- |
| Canonical repository         | `https://github.com/codex13labs/devenv-hello-world`           |
| Baseline branch and revision | `main` at `5b4ce11`                                           |
| Release                      | signed `v0.1.0-rc.1` GitHub prerelease                        |
| Governance                   | pull requests, signed commits, linear history, four CI checks |
| Docker                       | Engine 29.7.2, Compose 5.5.0                                  |
| Podman                       | rootless 5.4.2, podman-compose 1.3.0                          |
| Dev Container CLI            | 0.89.0                                                        |
| Local browser command        | none discovered on `PATH`                                     |
| Baseline deterministic gates | 8 unit tests and 7 Doctor tests passed                        |

The host happened to provide Node.js 24 and pnpm 12, but the project requires
Node.js 26. The supported application toolchain remains container-owned; host
Node availability is not an acceptance prerequisite.

## Confirmed inconsistencies

### Docker-host smoke task depends on host pnpm

`task test:smoke` is described as a Docker-host task but delegates to
`pnpm run test:smoke`. With a controlled `PATH` containing Task, Bash, Docker,
and ordinary system commands but no pnpm, it exits before starting Compose:

```text
"pnpm": executable file not found in $PATH
task: Failed to run task "test:smoke"
```

The underlying `scripts/smoke/compose.sh` already owns the complete host-side
workflow and needs no host Node runtime.

### Windows command surface is ambiguous

The repository ships PowerShell host and workflow diagnostics, while public
Task tasks unconditionally invoke Bash for those same operations. `task doctor`
also embeds a POSIX shell test. A Windows learner with Task and PowerShell but
without Bash therefore receives a misleading cross-platform entrypoint.

### Windows agent detection assumes a Unix socket

`host.ps1` requires `SSH_AUTH_SOCK` before invoking `ssh-add -l`. Windows
OpenSSH can communicate with the `ssh-agent` service through its native IPC
mechanism without that Unix environment variable. The check can therefore
produce a false negative. A successful service state alone would be an equally
incorrect positive; actual `ssh-add` client-agent communication is required.

### Report aggregation accepts weakly validated evidence

The merger checks only a few top-level properties. It does not reject duplicate
diagnostic identifiers within or across selected contexts, inconsistent
summary counts, unknown statuses, invalid exit codes, or a report whose
declared context is incompatible with its checks. Such evidence must not imply
combined readiness.

### Visual acceptance is absent

The application has HTTP contract coverage but no controlled browser evidence.
Rendered layout, keyboard focus, live announcements, dependency error state,
recovery, mobile layout, and screenshot suitability remain unverified at this
baseline.

## Evidence boundaries

- Existing Docker, rootless Podman, headless Dev Container CLI, MySQL, and Git
  signature results remain valid for the baseline they name.
- Hosted Windows CI previously parsed PowerShell scripts; it did not execute a
  real Windows Docker Desktop, VS Code, WSL, or forwarded-agent workflow.
- Passing current `/tmp` probes does not identify the root cause of the
  historical report.
- Stable `v0.1.0` remains blocked on owner acceptance in the real GUI workflow.
