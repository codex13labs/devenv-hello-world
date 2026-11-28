# Project instructions

These instructions apply to the complete `devenv-hello-world` repository.

- Keep the application deliberately small and readable for first-time
  contributors. Prefer direct modules over framework-like abstractions.
- Keep Node.js, pnpm, MySQL, and development utilities container-owned in the
  documented learner workflow.
- Treat Docker as the primary engine and Podman as independently verified
  best effort. Never infer one engine's result from the other.
- Do not expose database ports, credentials, complete environments, private
  keys, host paths, or personal identity in application or diagnostic output.
- Doctor checks must be observational, bounded, dependency-aware, and safe to
  run repeatedly. Active probes require explicit opt-in and owned cleanup.
- Add or update tests and documentation with behavioral changes.
- Preserve stable diagnostic identifiers and HTTP response contracts.
- Use Conventional Commits with substantive English bodies and cryptographic
  signatures. Keep `main` linear and never merge intentionally broken labs.
- Use isolated Compose project names for tests. Remove only resources proven
  to have been created by that test execution; never run global prune commands.
- Keep generated reports and the review archive under ignored `dist/`.
