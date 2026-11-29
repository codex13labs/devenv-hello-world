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

Fork the repository first if you plan to publish exercise commits. Public Git
history exposes the configured author identity; a GitHub `noreply` address is a
valid privacy choice. Clone your fork, or clone the canonical read-only source:

```bash
git clone git@github.com:codex13labs/devenv-hello-world.git
cd devenv-hello-world
```

Then:

1. Run the host diagnostic. WSL/Linux uses Bash:

   ```bash
   bash scripts/doctor/host.sh
   ```

   Windows Native uses Windows PowerShell 5.1 or PowerShell 7 without changing
   the machine execution policy globally:

   ```powershell
   powershell -NoProfile -File scripts/doctor/host.ps1
   ```

   `task doctor:host` provides the same platform dispatch when Task is
   installed. Follow your organization's policy if script execution is
   managed; the project does not change it.

2. Open `devenv-hello-world.code-workspace` in VS Code and choose **Reopen in
   Container**. Opening the repository folder directly is also supported.
3. In the container, verify the context and start watch mode:

   ```bash
   task doctor:container
   task dev
   ```

4. Open forwarded port `3000`. In a second container terminal run:

   ```bash
   task doctor:app
   task check
   task test:integration
   ```

5. Stop the foreground app with <kbd>Ctrl</kbd>+<kbd>C</kbd>. Closing VS Code
   uses `stopCompose`; `task compose:down` on the host removes project
   containers and its network while preserving the named database volume.

`task setup` is run automatically after the Dev Container is created and may be
repeated safely. Watch mode restarts the server after a source edit; browser
reload remains manual.

## Everyday commands

| Command                   | Run from                   | Purpose                                      |
| ------------------------- | -------------------------- | -------------------------------------------- |
| `task`                    | container or equipped host | List commands and contexts                   |
| `task setup`              | container                  | Frozen dependency installation               |
| `task dev` / `task start` | container                  | Watch source / run compiled app              |
| `task check`              | container                  | Format check, lint, types, unit tests, build |
| `task test:integration`   | isolated stack container   | Real MySQL tests                             |
| `task test:smoke`         | Docker host                | Owned end-to-end Compose smoke test          |
| `task test:browser`       | Docker host                | Chromium acceptance and publication captures |
| `task doctor:*`           | named context              | Non-destructive diagnostics                  |
| `task compose:stop`       | container host             | Stop and preserve containers/data            |
| `task compose:down`       | container host             | Remove containers/network, preserve data     |
| `task clean`              | repository                 | Remove build/coverage output, never reports  |

See [development workflow](docs/development/workflow.md),
[HTTP contracts](docs/architecture/http-api.md),
[diagnostics](docs/diagnostics/README.md), and the
[learning labs](labs/README.md) for exact behavior.

## Project principles

- No private keys or host-wide configuration are copied into containers.
- Diagnostics observe and explain; they do not install, repair, or publish.
- Database traffic remains on the project network.
- All project commits and annotated tags are cryptographically signed.
- Temporary test resources use isolated names and are removed after tests.
- Unsupported or untested environments are reported honestly, never inferred.

## Repository status

Version `0.1.0` is a release candidate. Docker, the headless Dev Container
lifecycle, application, MySQL, diagnostics, Chromium rendering, and local
signing are verified on the available WSL 2 environment. Real VS Code
GUI/agent forwarding and Windows Native execution remain separate gates.
Rootless Podman build and Compose runtime are verified independently, while
Podman-backed Dev Containers remain untested. The textbook reference revision
is the annotated, signed `v0.1.0-rc.2` tag; `v0.1.0-rc.1` remains a historical
pre-E1.2 checkpoint. No stable tag is justified until the manual gates are
evidenced.

The complete owner procedure is
[`docs/acceptance/manual-windows-wsl.md`](docs/acceptance/manual-windows-wsl.md).

## License

Code is licensed under the MIT License. Original educational documentation is
licensed under CC BY 4.0. Individual files carry SPDX metadata where practical;
see `REUSE.toml` and `LICENSES/` once introduced.
