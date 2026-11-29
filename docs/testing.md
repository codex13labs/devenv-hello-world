# Testing and acceptance

Automated suites and acceptance tests answer different questions. `task check`
is deterministic and database-free; integration and smoke suites exercise a
real, isolated MySQL service. GUI, agent-forwarding, and GitHub status remain
manual unless those exact interfaces are used. Browser automation is reported
separately from the Windows/VS Code forwarded-port workflow.

## Automated gates

| Command                 | Coverage                                              | Expected context      |
| ----------------------- | ----------------------------------------------------- | --------------------- |
| `task check`            | format, lint, types, unit tests, build                | development container |
| `task test:doctor`      | report contracts, redaction, failure semantics        | development container |
| `task test:integration` | API, MySQL, concurrency, readiness                    | isolated test stack   |
| `task test:smoke`       | development runtime, health, counter, and persistence | Docker host           |
| `task test:browser`     | Chromium UI, WCAG, failures/recovery, screenshots     | Docker host           |
| `task compose:config`   | resolved Compose model                                | container host        |

The smoke script generates a unique Compose project name, binds the app to an
ephemeral loopback port, and uses a trap to remove only its own containers,
network, and volumes. It never invokes a global prune operation.

The browser suite uses a separate digest-pinned Playwright image and an
isolated Compose project. Browser packages stay outside the normal development
image. A trap removes the suite's containers, network, volumes, dependency
volume, and generated project image. Publication screenshots and captions are
documented under `docs/assets/screenshots/`.

## v0.1 acceptance evidence

This matrix records the execution environment available during preparation:
Debian 13.6 on WSL 2, x86_64; Docker Engine 29.7.2 with Compose 5.5.0; and
rootless Podman 5.4.2 with podman-compose 1.3.0. A `PASS` applies only to the
named interface, not to a similar GUI or operating system.

| ID       | Status  | Evidence / boundary                                                                       |
| -------- | ------- | ----------------------------------------------------------------------------------------- |
| AT-01    | PASS    | Fresh SSH clone of the published canonical `main` completed successfully                  |
| AT-02    | NOT RUN | VS Code workspace file validated, but no GUI session was controlled                       |
| AT-03    | PASS    | Dev Container CLI 0.89.0 built, started, executed in, and removed an isolated lifecycle   |
| AT-04    | PASS    | `pnpm install --frozen-lockfile` succeeded without host Node as a prerequisite            |
| AT-05    | PASS    | WSL/Linux host Doctor required automated checks returned exit 0                           |
| AT-06    | BLOCKED | Headless container checks passed; real VS Code SSH-agent forwarding requires GUI evidence |
| AT-07    | PASS    | Foreground development server answered HTTP in the owned stack                            |
| AT-08    | PASS    | Real Chromium rendered desktop/mobile states and captured nine publication screenshots    |
| AT-09    | PASS    | API increment performed an atomic MySQL write                                             |
| AT-10    | PASS    | Subsequent reads returned the persisted value                                             |
| AT-11    | PASS    | Source edit restarted `tsx`, changed HTTP output, and the restored edit restarted again   |
| AT-12    | PASS    | quality, unit, Doctor, integration, and smoke suites passed locally                       |
| AT-13/14 | PASS    | app restart preserved the database counter                                                |
| AT-15/16 | PASS    | Compose stop/start and recreation preserved named-volume data                             |
| AT-17/18 | PASS    | ordinary and no-cache Docker image builds completed                                       |
| AT-19/20 | PASS    | DB stop yielded live 200 and ready 503; restart restored ready 200                        |
| AT-21/22 | PASS    | disposable branch, signed commit, and local cryptographic verification succeeded          |
| AT-23    | PASS    | Signed `main` was pushed explicitly and its remote hash matched the local hash            |
| AT-24    | PASS    | GitHub API reports the published signed `main` commit as cryptographically verified       |
| AT-25    | PASS    | Fresh published clone completed frozen setup and all deterministic quality gates          |
| AT-26    | PASS    | ordinary down/up reused the named database volume                                         |
| AT-27    | PASS    | isolated volume removal reset only the disposable test counter                            |
| AT-28    | PASS    | controlled Doctor failures produced accurate status and left no owned resources           |

E1.2 additionally passed real Chromium checks for keyboard focus, serious and
critical axe-core findings, network failure/recovery, controlled counter 503,
MySQL outage/recovery, and responsive stacking. This does not claim a manual
screen-reader run or a Windows browser launched through VS Code's Ports panel;
those remain in `docs/acceptance/manual-windows-wsl.md`.

The protected E1.2 merge and both CI-action update pull requests passed all four
required jobs for quality, Docker Compose/browser acceptance, the Dev Container
lifecycle, and Windows PowerShell. The ignored reference-baseline package
records the exact final main run and release-tag evidence produced after the
tracked release commit.

## Manual release checklist

1. Open the workspace in VS Code on the primary WSL profile and choose **Reopen
   in Container**.
2. Run `task doctor:container` and confirm the forwarded agent and disposable
   signature checks pass without copying a private key.
3. Run `task dev`, open the VS Code-forwarded port in the Windows browser,
   increment and refresh, then edit/restore the greeting and observe restart.
4. Inspect the pushed signed commit and `v0.1.0-rc.2` tag on GitHub for
   **Verified** status and confirm the remote CI run passes.
5. Exercise the PowerShell host and workflow entrypoints on supported Windows
   Native if that profile is to be advertised as verified.

Only after these gates are evidenced should an owner create signed stable tag
`v0.1.0`; the release candidate does not make that claim.
