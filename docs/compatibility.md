# Supported environments and limitations

## Verified profiles

| Layer                   | Result  | Verified detail                                                         |
| ----------------------- | ------- | ----------------------------------------------------------------------- |
| WSL/Linux host          | PASS    | Debian 13.6, WSL 2 kernel 6.18.33.2, x86_64                             |
| Docker build/runtime    | PASS    | Engine 29.7.2; pinned image build and non-root runtime                  |
| Docker Compose          | PASS    | Compose 5.5.0; health, network, persistence, outage/recovery            |
| Dev Container CLI       | PASS    | CLI 0.89.0 headless lifecycle, setup, exec, cleanup                     |
| Podman build/runtime    | PASS    | rootless Podman 5.4.2; non-root development image                       |
| Podman Compose          | PASS    | podman-compose 1.3.0; database health, DNS, DB port, cleanup            |
| Chromium browser        | PASS    | Playwright 1.64.1; UI, WCAG, persistence, outage/recovery               |
| VS Code GUI integration | NOT RUN | workspace/config exist; GUI attach and forwarding need manual evidence  |
| Windows Native          | PARTIAL | PowerShell parsed on a Windows 2025 CI runner; host behavior is NOT RUN |

Docker is the primary v0.1 engine. Podman is best-effort: the `Containerfile`
build and actual Compose services work in the tested rootless environment, but
Dev Container CLI and VS Code Dev Containers were not tested against Podman.
podman-compose emitted an OCI-format warning that the `SHELL` instruction is
ignored; the relevant image build, runtime health, and commands still passed.
Fully qualified registry references are required because the host correctly has
no implicit short-name search policy.

During E1.2, `podman-compose exec --detach` left its caller attached while the
process itself ran correctly. Runtime checks continued with direct
project-scoped `podman exec`. Treat this as a provider-specific lifecycle
difference; it is not evidence of Podman Dev Container or VS Code support.

## Known limitations

- Headless Compose does not copy safe host Git configuration or forward the SSH
  agent. Container signing checks are therefore incomplete there by design.
- A Dev Container CLI lifecycle does not certify VS Code GUI attachment,
  extension-host placement, port forwarding, or SSH-agent forwarding.
- Isolated Chromium acceptance does not certify VS Code GUI port forwarding or
  a Windows browser launched from the Ports panel.
- Windows PowerShell 5.1/7 behavior is not claimed until run on Windows Native.
- The protected E1.2 merge and subsequent pinned CI-action updates passed the
  quality, Compose/browser, Dev Container, and Windows PowerShell jobs on
  `main`; the reference package records the exact release run.
- Local SSH signature verification is distinct from GitHub's **Verified** badge.
- Doctor does not infer that a configured nonempty name/email is the owner's
  intended public identity.
- The historical `/tmp` problem remains unidentified. Current Docker and
  headless Dev Container probes successfully created, executed, read, and
  removed temporary files; no speculative security workaround was introduced.

Observed image, volume, timing, and runtime-memory measurements are recorded in
`docs/resource-measurements.md`. They describe one WSL/Docker run and are not
universal minimum requirements.

The sample database credentials in `compose.yml` and `.env.example` are scoped
to a private, local demonstration network. They are not production secrets and
must not be reused for a deployed service.
