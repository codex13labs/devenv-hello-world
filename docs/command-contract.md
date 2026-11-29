# Public command contract

Application tools run inside the development container. A learner does not need
Node.js, pnpm, or Python on the host. The machine-readable companion is
`docs/command-contract.json`.

| Command                   | Run from                                 | Host prerequisites              | Effect and cleanup                                                                        |
| ------------------------- | ---------------------------------------- | ------------------------------- | ----------------------------------------------------------------------------------------- |
| `task setup`              | development container                    | none                            | frozen dependency installation in the named volume                                        |
| `task dev`                | development container                    | none                            | foreground watch server; stop with Ctrl+C                                                 |
| `task check`              | development container or CI              | none                            | quality gates; regenerates ignored `build/`                                               |
| `task test:integration`   | container in isolated test stack         | Docker/CI owns stack            | real MySQL tests; orchestrator removes its resources                                      |
| `task test:smoke`         | WSL/Linux Docker host or CI              | Bash, Docker, Compose, curl, jq | unique stack; trap removes its containers, network, volumes, and image; no host Node/pnpm |
| `task test:browser`       | WSL/Linux Docker host or CI              | Bash, Docker, Compose           | isolated Chromium healthy/outage/recovery suite; trap removes owned runtime resources     |
| `task lab:validate`       | development container                    | none                            | validates the first-contribution JSON with the container-owned Node.js runtime            |
| `task acceptance:collect` | Windows or WSL/Linux host                | PowerShell or Bash respectively | writes selected, sanitized acceptance metadata under ignored `dist/`                      |
| `task doctor`             | Windows, WSL/Linux, or container         | Task plus platform entrypoint   | dispatches to PowerShell on Windows, Bash on WSL/Linux, or container checks               |
| `task doctor:host`        | Windows or WSL/Linux host                | PowerShell or Bash respectively | writes `dist/doctor/host*.json` in shared workspace                                       |
| `task doctor:workflow`    | Windows or WSL/Linux host                | Git, SSH, platform shell        | disposable signing workflow; no push unless explicitly active, and dry-run only           |
| `task doctor:container`   | development container                    | container toolchain             | writes the container report to shared workspace                                           |
| `task doctor:app`         | development container with app running   | container Node/pnpm             | HTTP contracts and rollback-only counter probe                                            |
| `task doctor:report`      | development container after all contexts | container Node/pnpm             | validates and merges compatible reports into `dist/doctor/summary.json` and `report.md`   |
| `task compose:config`     | Docker/Podman host                       | selected Compose provider       | resolves and validates the committed direct-stack Compose model                           |
| `task compose:status`     | Docker/Podman host                       | selected Compose provider       | lists services only for the direct project named by `COMPOSE_PROJECT_NAME`                |
| `task compose:logs`       | Docker/Podman host                       | selected Compose provider       | prints bounded logs only for the named direct project                                     |
| `task compose:stop`       | Docker/Podman host                       | selected Compose provider       | stops the named direct project while preserving containers and volumes                    |
| `task compose:down`       | Docker/Podman host                       | selected Compose provider       | removes named direct-stack containers/network while preserving volumes                    |

On Windows without Task, the supported explicit equivalents are:

```powershell
powershell -NoProfile -File scripts/doctor/host.ps1
powershell -NoProfile -File scripts/doctor/workflow.ps1
```

PowerShell 7 may replace `powershell` with `pwsh`. Node-based application and
report commands intentionally have no Windows-host fallback; run them inside
the development container.

VS Code Dev Containers may generate Compose overrides and a distinct project
name. Use **Dev Containers: Rebuild Container**, **Reopen Folder in WSL**, or
**Close Remote Connection** for that GUI-managed lifecycle. Host `compose:*`
tasks never discover or stop arbitrary label-matching projects.
