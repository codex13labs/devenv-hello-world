# ADR 0001: Use a container-owned development toolchain

- Status: Accepted
- Date: 2026-11-28

## Context

Learners begin with different Windows and Linux workstations. Requiring matching
host versions of Node.js, pnpm, MySQL, and test tools creates setup drift before
the first exercise.

## Decision

Build one non-root development image containing the pinned project toolchain.
The learner host requires Git, SSH, VS Code with Dev Containers, and a supported
container engine, but no application runtime.

## Consequences

Frozen dependency installation and tests run consistently. Image updates become
explicit reviewed changes. Container build and Dev Container attach are real
acceptance gates rather than assumptions based on Compose syntax.
