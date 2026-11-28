# ADR 0003: Isolate the database behind Compose

- Status: Accepted
- Date: 2026-11-28

## Context

Publishing MySQL or assigning global container names can collide with existing
workstation services and increases exposure beyond the demonstration.

## Decision

Use portable Compose services, a project-scoped network, and a named volume.
Publish only the application on loopback when a CLI test needs host access.
Do not publish the database or set `container_name`.

## Consequences

Ordinary stop/down preserves learner data. Destructive reset is explicit and
scoped. Every automated run needs a unique Compose project name and verified
cleanup. Docker and Podman results must be measured independently.
