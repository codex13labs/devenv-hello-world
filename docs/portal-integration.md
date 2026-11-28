# Codex 13 Portal integration handoff

## Canonical project contract

- Repository: `git@github.com:codex13labs/devenv-hello-world.git`
- Browser address: `https://github.com/codex13labs/devenv-hello-world`
- Workspace: `devenv-hello-world.code-workspace`
- Application: `http://localhost:3000`
- Primary flow: fork, SSH clone, host Doctor, reopen the workspace in the Dev
  Container, container Doctor, `task dev`, application Doctor, `task check`
- Stop flow: stop foreground process, then host-side `task compose:stop` or
  `task compose:down`; ordinary down preserves named volumes

The book should teach the narrative and link here for executable commands. It
should not duplicate implementation details that can drift.

## HTTP and task references

| Endpoint                      | Expected example                                         |
| ----------------------------- | -------------------------------------------------------- |
| `GET /api/hello`              | greeting plus application name and version               |
| `GET /api/info`               | runtime/platform metadata and current database readiness |
| `GET /health/live`            | HTTP 200 while the process can serve requests            |
| `GET /health/ready`           | HTTP 200 when MySQL is usable; otherwise HTTP 503        |
| `GET /api/counter`            | current persistent counter                               |
| `POST /api/counter/increment` | atomically increments and returns the counter            |

The exact schemas are in `docs/architecture/http-api.md`. Supported tasks and
contexts are listed by `task --list`; the essential commands are `setup`,
`dev`, `start`, `build`, `check`, the explicit test suites, `doctor:*`, and
scoped `compose:*` lifecycle tasks.

## Diagnostic integration

The stable families are `HOST`, `VSC`, `TASK`, `GIT`, `SSH`, `DKR`, `CNT`,
`RTM`, `DB`, `APP`, and `WF`; expanded IDs and remediation live in
`scripts/doctor/catalog/checks.json`. `portalProblemId` is deliberately `null`
until the existing publication is inspected and a real mapping is approved.
Reports use `scripts/doctor/schemas/report.schema.json` and write share-safe JSON
plus Markdown under ignored `dist/doctor/`.

## Required book changes

1. Replace provisional clone commands with the canonical SSH URL above and
   describe forking before exercises that learners may publish.
2. Name the workspace and distinguish host, development-container, and database
   contexts before presenting commands.
3. Use the exact tasks/endpoints above and state that MySQL is not exposed on a
   host port.
4. Explain Doctor status/exit semantics; do not turn stable IDs into Portal
   links until mappings are verified.
5. Distinguish Docker primary support, tested rootless Podman Compose, and the
   still-manual Windows/GUI gates described in `docs/compatibility.md`.
6. Replace any speculative `/tmp` cause with the evidence and unresolved scope
   documented here. Do not recommend disabling security controls.
7. Link the first-contribution and deterministic-conflict branches, including
   the privacy warning for public Git identities.

The external Portal repository and its current URLs were not supplied or
modified. Publication editors must verify link placement, translated wording,
screenshots, and problem-ID mappings against the actual PL/EN book.
