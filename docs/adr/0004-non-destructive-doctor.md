# ADR 0004: Keep DevEnv Doctor non-destructive

- Status: Accepted
- Date: 2026-11-28

## Context

Diagnostics run on machines containing unrelated repositories, containers, SSH
identities, and configuration. Automatic repair could destroy data or conceal
the evidence needed to teach troubleshooting.

## Decision

Doctor observes, classifies, sanitizes, and recommends. It never installs,
repairs, reconfigures daemons, changes the live repository, or publishes.
Potentially mutating probes require explicit opt-in, unique ownership markers,
timeouts, and narrow cleanup.

## Consequences

Some checks produce `MANUAL`, `SKIP`, or `ERROR` rather than a green result.
Readiness remains honest, and remediation stays under the learner's control.
