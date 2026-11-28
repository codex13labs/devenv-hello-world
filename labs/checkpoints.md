# Educational checkpoints

| Tag                       | Demonstrates                                                      |
| ------------------------- | ----------------------------------------------------------------- |
| `learning/00-empty`       | Signed empty root and authentic project starting point            |
| `learning/01-foundation`  | Scope, licensing, conventions, collaboration, and ADRs            |
| `learning/02-devenv`      | Validated container, Compose, Dev Container, workspace, and tasks |
| `learning/03-hello-world` | First Fastify endpoint and runtime information                    |
| `learning/04-database`    | MySQL readiness and atomic persistent counter                     |
| `learning/05-playground`  | Responsive vanilla browser playground                             |
| `learning/06-quality`     | Formatting, linting, types, unit, integration, and smoke gates    |
| `learning/07-doctor`      | Cross-context, non-destructive diagnostics                        |
| `learning/08-ci`          | GitHub Actions and dependency maintenance                         |
| `learning/09-complete`    | Complete v0.1 release candidate and documentation                 |

Tags are annotated and SSH-signed. Inspect one locally with:

```bash
git show learning/06-quality
git verify-tag learning/06-quality
```

Checking out a tag creates a detached `HEAD`. Create a branch before editing:

```bash
git switch --create explore-quality learning/06-quality
```
