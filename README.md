# devenv-hello-world

`devenv-hello-world` is the Codex 13 Labs reference project for learning how
to turn a fresh workstation into a reproducible development environment. It
pairs a deliberately small TypeScript application with a container-owned
toolchain, MySQL, diagnostics, tests, and an educational Git history.

The project accompanies the Codex 13 Portal publication _From Zero to a
Working Developer Environment_. The Portal provides the teaching narrative;
this repository provides the executable reference.

## What you will run

- a Fastify API and static browser playground on port `3000`;
- a private MySQL service with a persistent demonstration counter;
- a non-root development container with Node.js, pnpm, Git, Task, and common
  diagnostic tools;
- DevEnv Doctor checks for the host, container, application, and Git workflow.

The learner host does not need Node.js, pnpm, or MySQL. Docker is the primary
container engine for version 0.1. Podman compatibility is best effort and is
reported separately.

## Quick start

1. Fork the repository if you want to publish exercise commits, then clone it
   over SSH.
2. Run the host diagnostic directly:

   ```bash
   bash scripts/doctor/host.sh
   ```

3. Open `devenv-hello-world.code-workspace` in VS Code and choose **Reopen in
   Container**.
4. In the container, run:

   ```bash
   task setup
   task doctor:container
   task dev
   ```

5. Open the forwarded port `3000`, then run `task doctor:app` and `task check`
   in a second terminal.

The implementation is introduced incrementally. Commands shown above become
available at their corresponding signed learning checkpoints; use the latest
release candidate for the complete flow.

## Project principles

- No private keys or host-wide configuration are copied into containers.
- Diagnostics observe and explain; they do not install, repair, or publish.
- Database traffic remains on the project network.
- All project commits and annotated tags are cryptographically signed.
- Temporary test resources use isolated names and are removed after tests.
- Unsupported or untested environments are reported honestly, never inferred.

## Repository status

Version `0.1.0` is under implementation. Stable release readiness requires
real Docker, Dev Container, WSL/VS Code, signing, GitHub, and CI evidence. Until
those gates are complete, release-candidate tags describe the verified scope.

## License

Code is licensed under the MIT License. Original educational documentation is
licensed under CC BY 4.0. Individual files carry SPDX metadata where practical;
see `REUSE.toml` and `LICENSES/` once introduced.
