# DevEnv Doctor

Doctor observes one context at a time and produces share-safe evidence. It does
not install packages, change host/container configuration, publish Git refs,
stop learner services, or repair failures. Active container/network probes run
only with explicit opt-in and clean only their uniquely named resources.

## Entry points

| Context                  | Command                                                                       |
| ------------------------ | ----------------------------------------------------------------------------- |
| WSL/Linux host           | `bash scripts/doctor/host.sh` or `task doctor:host`                           |
| Windows Native host      | `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/doctor/host.ps1` |
| Development container    | `task doctor:container`                                                       |
| Running app/database     | `task doctor:app` (`APP_URL=...` optional)                                    |
| Git/SSH workflow         | `task doctor:workflow` or `scripts/doctor/workflow.ps1`                       |
| Compatible local reports | `task doctor:report`                                                          |

`task doctor` dispatches only the current host/container context. It does not
silently run host commands from a container or start the application.

## Options

Bash entrypoints accept:

- `--strict`: warnings make the result unsuccessful;
- `--offline`: network checks become visible `SKIP`, never `PASS`;
- `--active`: run planned, bounded, owned disposable probes;
- `--json`: print JSON after readable output;
- `--profile NAME`: override detected profile for investigation;
- `--output PATH`: safe project-relative JSON destination.

The application entrypoint also accepts `--url URL`. PowerShell uses equivalent
single-dash parameters such as `-Strict`, `-Offline`, and `-Output`.

## Status and exit semantics

| Status   | Meaning                                                      |
| -------- | ------------------------------------------------------------ |
| `PASS`   | The named behavior was actually verified                     |
| `FAIL`   | The environment did not meet an applicable requirement       |
| `WARN`   | Advisory risk; fails only under strict mode                  |
| `SKIP`   | A dependency, opt-in, or online prerequisite was unavailable |
| `MANUAL` | Automation cannot establish the behavior; never implies pass |
| `N/A`    | The check does not apply to the selected profile             |
| `ERROR`  | Doctor itself could not execute or interpret the check       |

Exit `0` means all required applicable automated checks recorded by that
invocation passed. Exit `1` is an environment failure (or strict warning), exit
`2` is incomplete/error, and exit `3` is a bad invocation. Optional manual or
active checks remain visible without misrepresenting automated readiness.

## Catalog groups

The authoritative catalog is
`scripts/doctor/catalog/checks.json`. Identifiers are stable; optional
`portalProblemId` values are deliberately `null` until verified Portal mappings
exist.

| Range           | Purpose                                            |
| --------------- | -------------------------------------------------- |
| `HOST-001..009` | OS/profile, resources, user, filesystem, workspace |
| `VSC-001..003`  | VS Code and extension-host evidence                |
| `TASK-001`      | Task availability                                  |
| `GIT-001..007`  | Host Git identity/signing configuration            |
| `SSH-001..004`  | Host agent and GitHub authentication               |
| `DKR-001..011`  | Engine, Compose, Buildx, active isolation probes   |
| `CNT-001..011`  | Container context, ownership, tools, network       |
| `RTM-001..005`  | Node, pnpm, TypeScript, Task, frozen graph         |
| `GIT-101..104`  | Container Git/worktree configuration               |
| `SSH-101..106`  | Forwarded agent and cryptographic commit probe     |
| `DB-001..003`   | Connection, query, expected schema                 |
| `APP-001..011`  | UI/API/database contracts and report completeness  |
| `WF-001..009`   | Non-mutating branch/commit/sign/push workflow      |

## Manual verification that remains distinct

The CLI cannot prove which VS Code extension host is active, that the GUI
attached correctly, that VS Code forwarded the agent or port, that a browser
rendered accessibly, that a real push passed all remote rules, or that GitHub
shows **Verified**. These steps belong to the acceptance matrix and remain
manual unless that exact interface was exercised.
