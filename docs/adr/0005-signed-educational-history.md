# ADR 0005: Preserve a signed educational Git history

- Status: Accepted
- Date: 2026-11-28

## Context

The commit sequence is itself teaching material. A retrospective code dump
would not demonstrate how a maintainable repository grows through coherent
decisions and verification.

## Decision

Keep `main` linear, use substantive Conventional Commits, sign every commit and
annotated tag with the owner's configured identity, and tag coherent learning
checkpoints. Publish intentionally divergent lab branches separately.

## Consequences

Intermediate revisions remain meaningful. Signing availability is a hard gate;
unsigned substitutes are not acceptable. Stable release tags require evidence
beyond source completeness.
