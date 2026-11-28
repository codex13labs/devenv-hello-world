# ADR 0006: Apply MIT and CC BY 4.0 through REUSE

- Status: Accepted
- Date: 2026-11-28

## Context

Executable examples should be easy to reuse, while original educational prose
requires attribution. Configuration formats do not all support SPDX comments.

## Decision

License code and configuration under MIT, educational documentation under
CC BY 4.0, and declare file coverage in `REUSE.toml` with canonical license
texts under `LICENSES/`.

## Consequences

Automated REUSE validation can identify unclassified files. Contributors must
preserve third-party notices and classify new paths when they extend the layout.
