# Architecture overview

## Purpose

The system is intentionally a small vertical slice of a professional local
development workflow. It demonstrates one browser, one HTTP process, and one
database without introducing a frontend framework, ORM, or host-side runtime.

```text
host browser -> loopback/forwarded :3000 -> Fastify dev service
                                             |
                                             +-> MySQL db:3306
                                                 (project network only)
```

Compose creates the `dev` and `db` services, a project-scoped network, and a
named MySQL volume. The same `dev` container is the VS Code Dev Container and
the command environment for pnpm, Task, tests, and diagnostics.

## Runtime boundaries

- `src/config` validates runtime configuration and exposes only safe values.
- `src/database` owns a bounded mysql2 pool and idempotent schema checks.
- `src/routes` implements versioned response contracts without leaking errors.
- `public` is dependency-free HTML, CSS, and JavaScript served by Fastify.
- `scripts/doctor` observes the host, container, application, and Git workflow.
- `database/init` initializes a fresh volume; application startup verifies but
  never resets existing counter data.

Liveness depends only on the HTTP process. Readiness performs a bounded database
and schema query, so it can fail and later recover without rebuilding or
restarting the application.

## Trust boundaries

Database credentials are development-only values and remain inside the Compose
network. MySQL is not published to the host. The repository directory is the
only project bind mount. The container is non-root and receives no Docker
socket, private key, whole `.ssh` directory, privileged mode, or unconfined
security option.

VS Code may forward an existing SSH agent socket. This delegates operations to
the host agent; it does not copy private key material. Headless container tests
cannot certify that GUI forwarding is configured correctly, so that acceptance
step remains separately recorded.

## Diagnostics

Doctor uses stable identifiers and a shared catalog. Each check produces one of
`PASS`, `FAIL`, `WARN`, `SKIP`, `MANUAL`, `N/A`, or `ERROR`. Dependency-aware
checks do not pretend to pass when a prerequisite is unavailable. Generated
JSON is schema-valid and sanitized before a Markdown summary is produced.

Active container or network probes are opt-in, named per run, bounded by
timeouts, and remove only resources they created. Doctor never installs tools,
changes Git configuration, publishes commits, or changes container daemons.
