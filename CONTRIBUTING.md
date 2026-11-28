# Contributing

Thank you for improving this educational reference. Keep changes focused,
readable by beginners, and supported by evidence.

## Before you start

1. Discuss substantial changes in an issue before investing in implementation.
2. Fork the repository for exercises or external contributions.
3. Clone over SSH and run the host Doctor.
4. Open `devenv-hello-world.code-workspace` and reopen it in the development
   container.
5. Create a short-lived branch from the current `main`.

Public Git commits expose the configured author name and email. A GitHub
`noreply` address is a valid privacy-preserving choice. Never add credentials,
private keys, environment dumps, or personal data to an exercise.

## Development checks

Run the narrowest relevant test while working, then the complete local gate:

```bash
task check
task test:integration
task test:doctor
task test:smoke
```

Integration and smoke tests create isolated resources and must remove them on
success and failure. Do not use global Docker or Podman cleanup commands.

## Commit convention

Use Conventional Commits 1.0.0 with an imperative English subject and a body
that explains context, change, rationale, impact, and verification. Example:

```text
feat(api): expose application liveness

Give container orchestrators a dependency-independent indication that the
HTTP process can serve requests.

Return a stable response contract from /api/health/live and cover it in the
Fastify injection tests.
```

Maintainer commits and annotated tags are cryptographically signed. Do not
disable signing to work around an unavailable key; resolve the signing setup
or ask a maintainer to take over the commit.

## Pull requests

- Keep one coherent concern per pull request.
- Update tests, contracts, Doctor catalog entries, and documentation together.
- Explain manual verification and explicitly list anything not run.
- Preserve stable API fields and diagnostic identifiers unless the change is
  intentionally versioned.
- Do not weaken container isolation or expose the database on the host.

By contributing, you agree that code is provided under MIT and original
educational documentation under CC BY 4.0.
