# Codex 13 Portal integration contract R2

## Publication identity and revision

- canonical repository: `https://github.com/codex13labs/devenv-hello-world`
- canonical SSH clone: `git@github.com:codex13labs/devenv-hello-world.git`
- workspace: `devenv-hello-world.code-workspace`
- reference candidate: annotated, signed `v0.1.0-rc.2`
- recommended tutorial revision: `v0.1.0-rc.2`; resolve and record its peeled
  commit with `git rev-parse v0.1.0-rc.2^{}` in publication build metadata
- historical candidate: `v0.1.0-rc.1` describes the pre-E1.2 baseline and must
  not be used as the source for E1.2 command or screenshot instructions
- application URL after forwarding: `http://localhost:3000`

No verified Codex 13 Portal publication URL was present in the repository. The
book must not invent one; editors should insert the known PL/EN routes outside
this repository.

## Runtime and host contract

The application is Node.js 26.13.1, TypeScript 6.0.3, Fastify 5.12.8 and MySQL
8.4.8 with a vanilla HTML/CSS/JavaScript frontend. pnpm 12.23.0 and Task 3.54.0
belong to the development image. The host does not need Node.js, pnpm, Python,
TypeScript, MySQL, or a browser-testing package.

Docker is the primary engine. The maintained WSL profile uses a Debian-based
distribution, the Linux filesystem, an engine accessible without routine
`sudo`, Git, OpenSSH, Task, VS Code and Dev Containers. Rootless Podman build
and Compose are verified separately; Podman-backed Dev Containers are not.

## Public command contexts

The authoritative machine-readable table is `docs/command-contract.json`.
Portal prose should use these entry points:

| Context                | Commands                                                                 |
| ---------------------- | ------------------------------------------------------------------------ |
| Windows Native host    | `task doctor:host`, `task doctor:workflow`, or direct `.ps1` entrypoints |
| WSL/Linux host         | `task doctor:host`, `task doctor:workflow`                               |
| Development container  | `task setup`, `task dev`, `task check`, `task doctor:container`          |
| Running application    | `task doctor:app`                                                        |
| Docker host / CI       | `task test:smoke`, `task test:browser`, explicit `compose:*` tasks       |
| First-contribution lab | `task lab:validate` inside the container                                 |
| Manual evidence host   | `task acceptance:collect`                                                |

On Windows, Task dispatches to Windows PowerShell without changing execution
policy. Direct equivalents are:

```powershell
powershell -NoProfile -File scripts/doctor/host.ps1
powershell -NoProfile -File scripts/doctor/workflow.ps1
```

The Node-based application Doctor and report merger are container-only. Host,
container, application and workflow reports are written to the shared ignored
`dist/doctor/` directory. Merge them inside the container with
`task doctor:report`.

## HTTP contract and visible behavior

| Request                       | Contract                                                                |
| ----------------------------- | ----------------------------------------------------------------------- |
| `GET /`                       | responsive playground HTML                                              |
| `GET /api/hello`              | greeting, service name and version                                      |
| `GET /api/info`               | safe runtime/platform data and database readiness                       |
| `GET /api/health/live`        | `200`, independently of MySQL                                           |
| `GET /api/health/ready`       | `200` when MySQL/counter are usable; controlled `503` otherwise         |
| `GET /api/counter`            | current non-negative persistent counter; controlled `503` on DB failure |
| `POST /api/counter/increment` | atomic increment and new value; controlled `503` on DB failure          |

Exact schemas are in `docs/architecture/http-api.md`. The browser UI shows the
project purpose, application and database status, real runtime information,
the persistent counter, explicit refresh and increment actions, meaningful
dependency errors, live status announcements and visible keyboard focus.

## Diagnostics and reports

Stable diagnostic families are `HOST`, `VSC`, `TASK`, `GIT`, `SSH`, `DKR`,
`CNT`, `RTM`, `DB`, `APP`, and `WF`. The authoritative IDs, contexts, profiles,
dependencies, required flags and remediation are in
`scripts/doctor/catalog/checks.json`. Preserve `portalProblemId: null`; no
verified Doctor-to-Portal problem mappings were supplied.

JSON reports implement `scripts/doctor/schemas/report.schema.json`; sanitized
Markdown companions and the combined report are written under `dist/doctor/`.
The merger names and ignores stale revisions without selecting them. It rejects
incompatible current versions/profiles, unknown, missing or duplicated checks,
changed required flags, inconsistent summaries, invalid exit semantics and
malformed input. Exit `2` means current evidence is incomplete or incompatible,
never readiness.

## Learning workflow

The maintained first-contribution procedure is
`labs/01-first-contribution/README.md`. It begins from the publication revision,
uses a fictitious display name, validates with the container Node.js runtime,
reviews staged content, creates a signed commit, verifies it locally, and may
push only to the learner's personal fork. It does not open an upstream PR.

The public `lab/git/first-commit`, conflict branches, and learning tags remain
immutable historical references. Publications that cite them must follow their
revision-specific content rather than silently assuming current `main` docs.

## Screenshots

The nine real Chromium captures `APP-S01` through `APP-S09`, their exact capture
environment, and Polish/English captions are in
`docs/assets/screenshots/README.md`. They cover initial readiness, runtime data,
counter change and persistence, MySQL outage/recovery, mobile layout, and
keyboard focus. Do not substitute CLI HTTP output for visual evidence.

## Verified compatibility and remaining gates

E1.2 verifies Docker build/Compose/runtime, MySQL, persistence, Chromium
rendering and interaction, current `/tmp` behavior, headless Dev Container CLI,
and local signing on WSL. Rootless Podman build/Compose remain secondary.

The owner must still execute `docs/acceptance/manual-windows-wsl.md` for real VS
Code GUI attachment, extension-host placement, Windows-browser port forwarding,
forwarded SSH agent, watch interaction, Windows Native scripts, a personal-fork
push and GitHub **Verified** presentation. A hosted Windows parser/runtime test
does not certify Docker Desktop or VS Code.

## Cleanup contract

Stop the foreground application first. Prefer VS Code lifecycle commands for a
VS Code-created environment. Direct base-Compose stacks use an explicit project
name with `task compose:stop` or `task compose:down`; ordinary down preserves
named data. Isolated smoke/browser tests remove only their owned resources.
Never teach a global Docker or Podman prune.

## Changes relative to R1

R2 corrects the health endpoint paths to `/api/health/*`, adds the formal public
command contexts and Windows dispatch, removes the host-pnpm smoke mismatch,
documents strict cross-context report aggregation, adopts the Node-based lab
validator, records real browser acceptance and screenshots, clarifies direct
Compose versus VS Code lifecycle control, adds observed resource measurements,
and provides the 25-step Polish owner acceptance handoff.

Stable `v0.1.0` remains intentionally withheld until the real Windows/WSL/VS
Code acceptance procedure is evidenced. The external Portal repository is not
modified by this contract.
