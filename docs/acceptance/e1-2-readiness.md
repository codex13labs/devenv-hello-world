# E1.2 release-candidate readiness

## Decision

Implementation readiness is **READY FOR PROTECTED PR REVIEW**. A canonical
`v0.1.0-rc.2` tag is **DEFERRED** until this feature branch is merged into
`main` after all required GitHub checks pass. Stable `v0.1.0` is **NOT READY**
because the real Windows 11/WSL 2/VS Code GUI, forwarded agent, Windows browser,
personal-fork push and GitHub **Verified** owner procedure has not run.

Baseline: `v0.1.0-rc.1` and
`5b4ce11bedb51ba9b71fdf48106c74fbb96c656e`.

## Confirmed and corrected issues

- The Docker-host smoke task invoked host pnpm. A controlled `PATH` without
  pnpm reproduced exit 201; the task now calls its Bash/Compose runner directly
  and passes with `PATH=/usr/bin:/bin`.
- Windows agent detection treated Unix `SSH_AUTH_SOCK` as a prerequisite. The
  PowerShell implementation now tests bounded `ssh-add` client-agent
  communication and distinguishes loaded, empty, unavailable, error and timeout
  states without treating service state alone as proof.
- Combined Doctor reports were structurally filtered but could overstate mixed
  evidence. Full schema/catalog semantics, current revision/tool version,
  context/profile, complete IDs, required flags, summaries and exit codes are
  now enforced.
- The first-contribution exercise relied on optional Python and ambiguous paths.
  It now uses a project-owned Node validator inside the Dev Container and has a
  tested privacy-safe, signed-fork workflow.
- Direct lifecycle tasks did not make their base-Compose/project-name boundary
  sufficiently explicit. The public contract now requires the actual project
  name and distinguishes VS Code overrides from direct base-model control.
- Browser rendering had never been exercised. Real Chromium coverage and nine
  publication screenshots now cover healthy, persistent, failure, recovery,
  responsive and keyboard states. Status changes are polite atomic live regions.
- The Portal R1 handoff contained incorrect `/health/*` paths. R2 uses the real
  `/api/health/*` contracts and adds exact command contexts and unresolved gates.

## Verification performed

| Area                              | Result  | Scope                                                               |
| --------------------------------- | ------- | ------------------------------------------------------------------- |
| formatting / lint / typecheck     | PASS    | Prettier, ESLint, TypeScript                                        |
| build / unit                      | PASS    | TypeScript build; 11 unit tests                                     |
| Doctor contracts                  | PASS    | 8 deterministic tests including semantic evidence rejection         |
| real database integration         | PASS    | 4 MySQL tests in an isolated Docker stack                           |
| Docker smoke without host pnpm    | PASS    | root, readiness, counter `0→1`, persistence, owned cleanup          |
| browser acceptance                | PASS    | 5 healthy scenarios plus MySQL outage and recovery phases           |
| accessibility automation          | PASS    | no axe-core serious/critical WCAG 2.0/2.1 A/AA findings             |
| ShellCheck / actionlint / REUSE   | PASS    | all shell entrypoints, current workflow, 117/117 licensed files     |
| PowerShell                        | PASS    | parser plus deterministic agent-classification runtime tests on 7.4 |
| Docker Compose lifecycle          | PASS    | status/logs/stop/down, persistence, explicit isolated project       |
| Dev Container CLI                 | PASS    | CLI 0.89.0, UID/GID, setup, `/tmp`, non-root, `task check`, cleanup |
| rootless Podman build/Compose     | PASS    | 5.4.2 + podman-compose 1.3.0, counter, outage/recovery, cleanup     |
| current `/tmp` behavior           | PASS    | create/write/read/delete in headless Dev Container                  |
| historical `/tmp` root cause      | UNKNOWN | not reproduced; no security control was weakened                    |
| Windows 11 / VS Code GUI workflow | NOT RUN | exact owner procedure prepared in Polish                            |

The browser image is optional, version/digest pinned, and outside the normal
development image. Observed performance and storage values are in
`docs/resource-measurements.md`; they are not universal requirements.

## Compatibility boundaries

Docker remains primary. Podman used its actual external provider and rootless
storage. `podman-compose exec --detach` left the caller attached even while the
application process was running; runtime validation therefore continued with
direct, project-scoped `podman exec`. This provider behavior does not invalidate
the Containerfile/Compose/runtime result and does not establish Podman-backed
Dev Containers or VS Code support.

Headless Dev Container CLI does not establish extension-host placement, VS Code
port forwarding, GUI temporary-file behavior, or real agent forwarding. Hosted
Windows PowerShell tests do not establish Windows Native Docker Desktop or VS
Code acceptance.

## Publication and release path

1. Publish `fix/reference-project-acceptance` and open a PR to protected `main`.
2. Require the observed four checks: Quality, Docker Compose, Dev Container and
   Windows PowerShell. The Compose check now also runs browser acceptance.
3. Owner executes `docs/acceptance/manual-windows-wsl.md` and returns the
   sanitized package with every `FAIL/BLOCKED/NOT RUN` ID identified.
4. After merge and passing main CI, update the R2 contract with the immutable
   merge SHA and, if acceptance supports it, create annotated signed
   `v0.1.0-rc.2` from `main`.
5. Keep stable `v0.1.0` withheld until the stable gate in `docs/release.md` is
   evidenced. Do not move `v0.1.0-rc.1` or any learning reference.

## Cleanup result

All E1.2 Docker and Podman containers, networks, volumes and project image tags
were removed after their owning test. No global prune/reset was used. Shared
engine and build caches were retained because they cannot be safely attributed
to only this execution. The official Playwright, PowerShell, ShellCheck,
actionlint, REUSE and pinned base images are cache entries, not running
resources; final review records whether task-pulled tags were retained or
removed.
