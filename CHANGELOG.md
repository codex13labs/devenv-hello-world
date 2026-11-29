# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions use
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.1.0-rc.2] - 2026-11-29

### Added

- Isolated real-Chromium acceptance for desktop/mobile rendering, persistent
  interaction, network and database failures, recovery, keyboard focus, and
  automated WCAG checks.
- Nine full-resolution publication screenshots with Polish and English captions.
- Polish Windows 11/WSL 2/VS Code owner acceptance procedure and sanitized
  evidence collectors.
- Machine-readable public command contract and observed resource measurements.

### Changed

- Host smoke testing no longer requires host Node.js or pnpm.
- Windows Doctor verifies actual OpenSSH agent communication without treating
  `SSH_AUTH_SOCK` or service state alone as proof.
- Combined Doctor reports reject stale, malformed, semantically incomplete, or
  cross-profile evidence.
- The first-contribution exercise uses the container-owned Node.js validator.
- CI uses digest-pinned `actions/checkout` 7.0.1 and `actions/setup-node` 7.1.0.

## [0.1.0-rc.1] - 2026-11-28

### Added

- Reproducible non-root Node.js development image, MySQL Compose service,
  VS Code workspace, Dev Container, and Task interface.
- Fastify/TypeScript reference application with vanilla web playground,
  liveness/readiness contracts, runtime information, and persistent counter.
- Unit, real-database integration, Compose smoke, diagnostic contract, and CI
  quality suites.
- Cross-context DevEnv Doctor with stable catalog, sanitized structured reports,
  timeouts, remediation, and real disposable Git signing probes.
- Signed educational checkpoints and first-contribution/merge-conflict labs.

### Security

- No private keys or container-engine sockets are copied or mounted.
- Database access stays within the project network.
- CI permissions are read-only and third-party actions/images are pinned.

### Known limitations

- Real VS Code GUI/SSH forwarding, browser rendering, and Windows Native host
  behavior require owner acceptance. CLI watch behavior, remote CI, and the
  published commit's GitHub **Verified** status were exercised successfully.
- Stable `v0.1.0` is intentionally withheld until those release gates pass.

[0.1.0-rc.2]: https://github.com/codex13labs/devenv-hello-world/releases/tag/v0.1.0-rc.2
[0.1.0-rc.1]: https://github.com/codex13labs/devenv-hello-world/releases/tag/v0.1.0-rc.1
