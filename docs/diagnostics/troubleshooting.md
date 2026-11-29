# Troubleshooting

Start with the first required `FAIL` or `ERROR`, then resolve its dependencies.
Later `SKIP` records often disappear once that prerequisite passes.

## Docker client exists but server fails

`DKR-001 PASS` with `DKR-002 FAIL` proves only the executable is installed.
Inspect the selected context (`DKR-004`) and start the intended engine through
its documented service mechanism. Do not change the global context or daemon
configuration merely to make Doctor green. On the primary WSL profile, routine
access should not require `sudo`.

## Compose config works but Dev Container fails

`DKR-007` validates the model, not the VS Code lifecycle. Run the headless CLI
with visible logs:

```bash
COMPOSE_PROJECT_NAME=devenv-hw-investigate devcontainer up \
  --workspace-folder . --config .devcontainer/devcontainer.json
```

Clean that exact project afterward with `docker compose --project-name
devenv-hw-investigate down --volumes --remove-orphans`. Do not prune globally.

## Container Git identity is missing

Plain `docker compose up` does not copy host Git configuration. Open through VS
Code Dev Containers and confirm `dev.containers.copyGitConfig`. `GIT-103/104`
must reflect actual container configuration; do not mount a private key or the
whole `.ssh` directory.

## Forwarded SSH agent is missing

`SSH-101 MANUAL` in a headless Compose session is expected. In a real VS Code
container, confirm the host agent is running before attach, then run `ssh-add
-l`. Doctor requires the configured signing public identity to match an agent
key and performs an actual disposable signed commit (`SSH-105/106`).

On Windows Native, Doctor does not use `SSH_AUTH_SOCK` as a prerequisite.
Windows OpenSSH can use its native agent transport. Doctor executes bounded
`ssh-add -l` communication and distinguishes an empty reachable agent, an
unavailable agent, an execution error, and a timeout. A running Windows service
alone is not accepted as evidence. Confirm which executables Git uses with
`git config --show-origin --get core.sshCommand` and `Get-Command ssh, ssh-add`;
do not change the owner's SSH configuration merely to satisfy a check.

## GitHub `ssh -T` exits nonzero

GitHub normally returns a success banner while denying shell access, commonly
with exit 1. Doctor parses the expected banner rather than treating that exit
alone as failure. It never disables host-key verification or silently trusts a
new key. Resolve unknown-host prompts against GitHub's published fingerprints.

## App live but not ready

`APP-005 PASS` plus `APP-006 FAIL` means Fastify responds but MySQL/schema does
not. Inspect `docker compose ps` and a bounded `task compose:logs -- db`; never
publish port 3306 just for troubleshooting. The app should return to ready after
MySQL health recovers.

## `/tmp` behaves differently

Run `task doctor:container` and optional host active probe `--active`. Record
whether creation, writing, permission change, or execution failed. Mount flags,
filesystem type, engine, container image, and GUI/headless context are distinct
variables. Do not infer the historical cause or disable AppArmor, SELinux,
`noexec`, or another security mechanism without evidence and authorization.
