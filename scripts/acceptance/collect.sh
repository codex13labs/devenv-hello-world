#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -Eeuo pipefail
umask 077

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly root
output="${1:-${root}/dist/acceptance/evidence/wsl-host-versions.txt}"
mkdir -p "$(dirname "${output}")"

record() {
  local label="$1"
  shift
  local value
  if value="$("$@" 2>&1)"; then
    printf '%s: %s\n' "${label}" "${value//$'\n'/; }"
  else
    printf '%s: NOT AVAILABLE\n' "${label}"
  fi
}

{
  printf 'Codex 13 E1.2 acceptance metadata\n'
  printf 'captured_utc: %s\n' "$(date --utc +'%Y-%m-%dT%H:%M:%SZ')"
  record repository_revision git -C "${root}" rev-parse HEAD
  record kernel uname -srmo
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    printf 'distribution: %s\n' "${PRETTY_NAME:-unknown}"
  fi
  record git git --version
  record ssh ssh -V
  record task task --version
  record docker_client docker version --format '{{.Client.Version}}'
  record docker_server docker version --format '{{.Server.Version}}'
  record docker_compose docker compose version --short
  record podman podman --version
  record podman_compose podman-compose --version
  record devcontainer devcontainer --version
  record vscode code --version
} >"${output}"

printf 'Sanitized acceptance metadata: %s\n' "${output}"
