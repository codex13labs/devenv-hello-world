# Development workflow

## Contexts

The host owns Git clone/fork operations, VS Code, SSH agent, and the Docker or
Podman client. The `dev` container owns Node.js, pnpm, Task, TypeScript, tests,
and the application process. The `db` container owns MySQL. Commands are not
silently forwarded between these contexts.

The primary v0.1 profile is WSL 2 with the repository on its Linux filesystem
and a native Docker Engine reachable without routine `sudo`. Windows Native
with Docker Desktop's Linux backend is an alternate profile. Docker Desktop WSL
integration is not treated as evidence for the primary native-engine profile.

## Start and edit

1. Run the host Doctor from the host shell.
2. Open `devenv-hello-world.code-workspace`.
3. Reopen in Container. Compose starts MySQL, waits for health, creates the
   non-root development container, and runs `task setup` with the frozen lock.
4. Run `task doctor:container`, then `task dev`.
5. Open forwarded port 3000. Save a TypeScript file to restart the server.

`tsx watch` restarts only the server process. It deliberately does not inject a
browser-reload client. Refresh the browser manually so the relationship between
source, process, request, and UI remains visible.

## Container lifecycle and persistence

The VS Code workflow should normally be controlled with **Reopen in Container**,
**Rebuild Container**, and **Close Remote Connection**. `shutdownAction` is
`stopCompose`, so closing the remote connection stops rather than deletes the
project services.

Host-side `compose:*` tasks resolve only the committed base `compose.yml`. The
default project name is `devenv-hello-world`; an isolated or externally named
stack must always be addressed explicitly, for example:

```bash
COMPOSE_PROJECT_NAME=my-devenv-demo task compose:status
COMPOSE_PROJECT_NAME=my-devenv-demo task compose:logs -- dev
COMPOSE_PROJECT_NAME=my-devenv-demo task compose:stop
COMPOSE_PROJECT_NAME=my-devenv-demo task compose:down
```

Use `docker compose ls` and container Compose labels to establish the actual
project name. Do not guess it from a container name. A VS Code-generated
override can change effective configuration; the base-file tasks are not a
general discovery or cleanup tool and must never be pointed at an unrelated
project.

| Operation                    | Containers           | Network   | Database volume | Dependency volume |
| ---------------------------- | -------------------- | --------- | --------------- | ----------------- |
| stop / VS Code `stopCompose` | stopped              | retained  | retained        | retained          |
| `task compose:down`          | removed              | removed   | retained        | retained          |
| ordinary up/reopen           | recreated or started | recreated | reused          | reused            |
| isolated test cleanup        | removed              | removed   | removed         | removed           |

There is no ordinary reset task. Removing the database volume destroys the
learner counter and must be an explicit, project-scoped Docker/Podman action.
Never run global prune commands for this project.

An isolated E1.2 lifecycle test confirmed that the explicit project name was
used by status, logs, stop, and down. The counter survived both stop/start and
ordinary down/recreation. See `docs/resource-measurements.md` for the observed
times, sizes, and cleanup boundary.

MySQL runs `database/init/001-create-schema.sql` only when initializing an empty
data directory. Application startup also performs compatible `CREATE TABLE IF
NOT EXISTS` and `INSERT IGNORE` operations. Neither path resets an existing demo
counter. Readiness checks the database and row; it does not migrate data.

## Git and SSH inside the container

The image contains Git and OpenSSH but no private key. VS Code copies safe Git
configuration and may forward the existing host SSH agent. The Compose file
does not mount the agent or `.ssh` directory. A plain headless Compose session
therefore reports container signing checks as incomplete; this is expected and
does not prove or disprove VS Code forwarding.

Verify in an attached VS Code container:

```bash
ssh-add -l
task doctor:workflow
```

Doctor creates and verifies commits only in a disposable repository. It never
changes the live branch, index, configuration, history, or remote refs.

## Dependency and image updates

- Keep exact versions in `package.json`, regenerate `pnpm-lock.yaml` with the
  declared pnpm version, then run frozen install and all quality gates.
- Keep base images at an explicit version and multi-platform manifest digest.
- Update Task version and both architecture-specific SHA-256 values together.
- Re-run Docker build, Compose, Dev Container, integration, smoke, REUSE, and
  signature checks. Treat Dependabot output as a proposal, not verification.

## `/tmp` evidence

The prior publication reported an imprecise temporary-directory problem. On the
verified WSL/Docker environment, the development image and headless Dev
Container both created, permissioned, executed, read, and removed a temporary
file successfully. This evidence does not identify the historical root cause or
certify VS Code GUI-specific temporary behavior. No security mechanism was
disabled and no speculative workaround was added.
