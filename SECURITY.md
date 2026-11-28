# Security policy

## Supported versions

Security fixes target the latest published `0.1.x` release candidate or stable
release. Historical learning tags intentionally preserve earlier states and do
not receive backports.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting feature for
`codex13labs/devenv-hello-world` if it is enabled. Otherwise contact the
repository owner privately through the verified organization contact shown on
GitHub. Do not open a public issue containing exploit details, credentials,
tokens, private keys, personal data, or raw diagnostic output.

Include the affected revision, reproduction steps, impact, and any suggested
mitigation. Remove secrets and personal paths from evidence. Maintainers will
acknowledge the report when the configured channel permits; no response-time
SLA is promised for this educational project.

## Scope

The example database credentials are local demo credentials for an isolated
Compose network. They must never be reused in another environment. This project
does not deploy a production service and does not accept live user data.
