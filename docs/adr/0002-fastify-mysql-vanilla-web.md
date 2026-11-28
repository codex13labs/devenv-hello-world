# ADR 0002: Use Fastify, mysql2, and a vanilla web interface

- Status: Accepted
- Date: 2026-11-28

## Context

The project must show an end-to-end developer environment while remaining
readable to beginners. A frontend framework or ORM would obscure the environment
lessons with unrelated abstractions.

## Decision

Use strict TypeScript with Fastify, mysql2 parameterized queries, and static
HTML/CSS/JavaScript. Keep modules direct and give every external operation a
bounded timeout.

## Consequences

The HTTP and SQL behavior is visible and testable. Schema evolution remains
manual and deliberately small. This architecture is an educational reference,
not a production application template.
