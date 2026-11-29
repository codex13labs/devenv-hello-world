#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/doctor/lib/common.sh
source "${script_dir}/lib/common.sh"

if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
  detected_profile="wsl-linux"
else
  detected_profile="linux"
fi
doctor_init host "$detected_profile" "$@"

active_container=""
active_network=""
active_temp=""
active_cleanup() {
  if [[ -n "$active_container" ]]; then docker rm --force "$active_container" >/dev/null 2>&1 || true; fi
  if [[ -n "$active_network" ]]; then docker network rm "$active_network" >/dev/null 2>&1 || true; fi
  if [[ -n "$active_temp" && -d "$active_temp" ]]; then find "$active_temp" -depth -delete; fi
}
trap 'active_cleanup; doctor_cleanup' EXIT INT TERM

kernel="$(uname -s 2>/dev/null || true)"
case "$kernel" in
  Linux) doctor_record HOST-001 PASS 'Linux kernel detected' ;;
  *) doctor_record HOST-001 FAIL "Unsupported kernel: ${kernel:-unknown}" ;;
esac

architecture="$(uname -m 2>/dev/null || true)"
case "$architecture" in
  x86_64|aarch64|arm64) doctor_record HOST-002 PASS "Architecture ${architecture}" ;;
  *) doctor_record HOST-002 FAIL "Architecture ${architecture:-unknown} is not in the tested image set" ;;
esac

memory_kib="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || true)"
if [[ "$memory_kib" =~ ^[0-9]+$ ]]; then
  memory_gib="$((memory_kib / 1024 / 1024))"
  if ((memory_kib >= 8 * 1024 * 1024)); then
    doctor_record HOST-003 PASS "Approximately ${memory_gib} GiB installed RAM; meets the 8 GiB recommendation"
  elif ((memory_kib >= 4 * 1024 * 1024)); then
    doctor_record HOST-003 WARN "Approximately ${memory_gib} GiB installed RAM; technical minimum met, 8 GiB recommended"
  else
    doctor_record HOST-003 WARN "Approximately ${memory_gib} GiB installed RAM; below the 4 GiB technical minimum"
  fi
else
  doctor_record HOST-003 WARN 'Physical memory could not be observed'
fi

disk_kib="$(df -Pk "$DOCTOR_ROOT" 2>/dev/null | awk 'NR==2 {print $4}' || true)"
if [[ "$disk_kib" =~ ^[0-9]+$ ]]; then
  disk_gib="$((disk_kib / 1024 / 1024))"
  if ((disk_kib >= 20 * 1024 * 1024)); then
    doctor_record HOST-004 PASS "Approximately ${disk_gib} GiB free; meets the 20 GiB recommendation"
  elif ((disk_kib >= 10 * 1024 * 1024)); then
    doctor_record HOST-004 WARN "Approximately ${disk_gib} GiB free; technical minimum met, 20 GiB recommended"
  else
    doctor_record HOST-004 WARN "Approximately ${disk_gib} GiB free; below the 10 GiB technical minimum"
  fi
else
  doctor_record HOST-004 WARN 'Workspace free space could not be observed'
fi

doctor_record HOST-005 PASS "Profile ${DOCTOR_PROFILE} selected"
if [[ "$DOCTOR_PROFILE" == wsl-linux ]]; then
  if grep -qi 'microsoft-standard-WSL2' /proc/sys/kernel/osrelease 2>/dev/null; then
    doctor_record HOST-006 PASS 'WSL 2 kernel marker detected'
  else
    doctor_record HOST-006 MANUAL 'WSL generation is not conclusively observable from this shell'
  fi
  case "$DOCTOR_ROOT" in
    /mnt/*|/run/desktop/mnt/*) doctor_record HOST-007 FAIL 'Repository is on a Windows-backed mount' ;;
    *) doctor_record HOST-007 PASS 'Repository path is on the Linux filesystem' ;;
  esac
else
  doctor_record HOST-006 N/A 'Not a WSL profile'
  doctor_record HOST-007 N/A 'Not a WSL profile'
fi

if [[ "$(id -u)" -eq 0 ]]; then
  doctor_record HOST-008 FAIL 'Current host shell runs as root'
else
  doctor_record HOST-008 PASS 'Current host shell uses a non-root account'
fi

write_probe="${DOCTOR_ROOT}/.doctor-write-$$"
if (umask 077 && : >"$write_probe") 2>/dev/null; then
  unlink "$write_probe"
  doctor_record HOST-009 PASS 'Project workspace accepts a private temporary file'
else
  doctor_record HOST-009 FAIL 'Project workspace is not writable by the current account'
fi

if command -v code >/dev/null 2>&1; then
  doctor_record VSC-001 PASS "$(code --version 2>/dev/null | head -n 1)"
  extensions="$(timeout "$DOCTOR_TIMEOUT_SECONDS" code --list-extensions 2>/dev/null || true)"
  if grep -qix 'ms-vscode-remote.remote-containers' <<<"$extensions"; then
    doctor_record VSC-002 PASS 'Dev Containers extension is listed by this VS Code CLI'
  else
    doctor_record VSC-002 MANUAL 'The CLI did not establish the Dev Containers extension in the required extension host'
  fi
  if [[ "$DOCTOR_PROFILE" == wsl-linux ]]; then
    if grep -qix 'ms-vscode-remote.remote-wsl' <<<"$extensions"; then
      doctor_record VSC-003 MANUAL 'WSL extension is listed; confirm its Windows extension host in the GUI'
    else
      doctor_record VSC-003 MANUAL 'WSL extension placement requires VS Code GUI verification'
    fi
  else
    doctor_record VSC-003 N/A 'Not a WSL profile'
  fi
else
  doctor_record VSC-001 WARN 'code command is unavailable in this shell'
  doctor_record VSC-002 SKIP 'VS Code CLI prerequisite is unavailable'
  doctor_record VSC-003 SKIP 'VS Code CLI prerequisite is unavailable'
fi

if command -v task >/dev/null 2>&1; then
  doctor_record TASK-001 PASS "Task $(task --version 2>/dev/null | head -n 1)"
else
  doctor_record TASK-001 WARN 'Task is unavailable on the host; direct Doctor entrypoints remain supported'
fi

if command -v git >/dev/null 2>&1; then
  doctor_record GIT-001 PASS "$(git --version)"
  git_version="$(git version | awk '{print $3}')"
  doctor_record GIT-002 PASS "Git ${git_version}"
  if [[ -n "$(git config --get user.name || true)" ]]; then doctor_record GIT-003 PASS 'Author name is configured'; else doctor_record GIT-003 FAIL 'Author name is missing'; fi
  if [[ -n "$(git config --get user.email || true)" ]]; then doctor_record GIT-004 PASS 'Author email is configured (correctness not inferred)'; else doctor_record GIT-004 FAIL 'Author email is missing'; fi
  commit_sign="$(git config --bool --get commit.gpgsign 2>/dev/null || true)"
  tag_sign="$(git config --bool --get tag.gpgSign 2>/dev/null || true)"
  if [[ "$commit_sign" == true && "$tag_sign" == true ]]; then doctor_record GIT-005 PASS 'Commit and tag signing are enabled'; else doctor_record GIT-005 FAIL 'Both commit.gpgsign and tag.gpgSign must be true'; fi
  if [[ "$(git config --get gpg.format || true)" == ssh ]]; then doctor_record GIT-006 PASS 'SSH signature format is configured'; else doctor_record GIT-006 FAIL 'gpg.format is not ssh'; fi
  if [[ -n "$(git config --get user.signingkey || true)" ]]; then doctor_record GIT-007 PASS 'A public signing identity is configured'; else doctor_record GIT-007 FAIL 'user.signingkey is missing'; fi
else
  for id in GIT-001 GIT-002 GIT-003 GIT-004 GIT-005 GIT-006 GIT-007; do doctor_record "$id" FAIL 'Git is unavailable'; done
fi

if command -v ssh >/dev/null 2>&1; then
  doctor_record SSH-001 PASS "$(ssh -V 2>&1 | head -n 1)"
else
  doctor_record SSH-001 FAIL 'OpenSSH client is unavailable'
fi
if [[ -n "${SSH_AUTH_SOCK:-}" ]] && timeout "$DOCTOR_TIMEOUT_SECONDS" ssh-add -l >/dev/null 2>&1; then
  doctor_record SSH-002 PASS 'SSH agent is reachable and holds at least one identity'
  agent_count="$(ssh-add -l 2>/dev/null | wc -l)"
  signing_key="$(git config --get user.signingkey 2>/dev/null || true)"
  signing_key="${signing_key#key::}"
  signing_fingerprint="$(printf '%s\n' "$signing_key" | ssh-keygen -lf - 2>/dev/null | awk '{print $2}' || true)"
  if [[ -n "$signing_fingerprint" ]] && ssh-add -l 2>/dev/null | grep -Fq "$signing_fingerprint" && ((agent_count >= 2)); then
    doctor_record SSH-003 PASS 'Configured signing identity is loaded and another agent identity is available'
  else
    doctor_record SSH-003 WARN 'Distinct authentication and signing identities were not conclusively established'
  fi
  if [[ "$DOCTOR_OFFLINE" == true ]]; then
    doctor_record SSH-004 SKIP 'Offline mode suppresses GitHub authentication'
  else
    set +e
    ssh_result="$(timeout "$DOCTOR_TIMEOUT_SECONDS" ssh -T git@github.com 2>&1)"
    ssh_code=$?
    set -e
    if grep -q 'successfully authenticated' <<<"$ssh_result"; then
      doctor_record SSH-004 PASS "GitHub returned its expected authentication banner (SSH exit ${ssh_code})"
    else
      doctor_record SSH-004 FAIL "GitHub authentication was not confirmed (SSH exit ${ssh_code})"
    fi
  fi
else
  doctor_record SSH-002 FAIL 'SSH agent is unavailable or has no identities'
  doctor_record SSH-003 SKIP 'SSH agent prerequisite failed'
  doctor_record SSH-004 SKIP 'SSH agent prerequisite failed'
fi

if command -v docker >/dev/null 2>&1; then
  doctor_record DKR-001 PASS "$(docker --version)"
  if docker info >/dev/null 2>&1; then
    doctor_record DKR-002 PASS 'Docker server is reachable'
    doctor_record DKR-003 PASS 'Docker server access succeeded without sudo'
    DOCTOR_ENGINE="docker $(docker version --format '{{.Server.Version}}' 2>/dev/null || true)"
    export DOCTOR_ENGINE
  else
    doctor_record DKR-002 FAIL 'Docker server is not reachable'
    doctor_record DKR-003 SKIP 'Docker server prerequisite failed'
  fi
  context="$(docker context show 2>/dev/null || true)"
  if [[ -n "$context" ]]; then doctor_record DKR-004 PASS "Docker context ${context}"; else doctor_record DKR-004 FAIL 'Docker context is not observable'; fi
  if docker compose version >/dev/null 2>&1; then doctor_record DKR-005 PASS "$(docker compose version)"; else doctor_record DKR-005 FAIL 'Docker Compose v2 is unavailable'; fi
  if docker buildx version >/dev/null 2>&1; then doctor_record DKR-006 PASS "$(docker buildx version | head -n 1)"; else doctor_record DKR-006 WARN 'Buildx is unavailable'; fi
  if docker compose --file "$DOCTOR_ROOT/compose.yml" config --quiet >/dev/null 2>&1; then doctor_record DKR-007 PASS 'Committed Compose model is valid'; else doctor_record DKR-007 FAIL 'Committed Compose model is invalid'; fi
else
  for id in DKR-001 DKR-002 DKR-003 DKR-004 DKR-005 DKR-006 DKR-007; do doctor_record "$id" FAIL 'Docker CLI is unavailable'; done
fi

if [[ "$DOCTOR_ACTIVE" != true ]]; then
  for id in DKR-008 DKR-009 DKR-010 DKR-011; do doctor_record "$id" SKIP 'Active probes require explicit --active'; done
elif ! doctor_has_status DKR-002 PASS; then
  for id in DKR-008 DKR-009 DKR-010 DKR-011; do doctor_record "$id" SKIP 'Docker server prerequisite failed'; done
else
  probe_image='alpine:3.22'
  if timeout 60 docker run --rm "$probe_image" true >/dev/null 2>&1; then doctor_record DKR-008 PASS 'Disposable container started and removed'; else doctor_record DKR-008 FAIL 'Disposable container startup failed'; fi

  active_temp="$(mktemp -d "${TMPDIR:-/tmp}/devenv-doctor-bind.XXXXXX")"
  if timeout "$DOCTOR_TIMEOUT_SECONDS" docker run --rm --volume "${active_temp}:/probe" "$probe_image" sh -c 'printf ok > /probe/result' >/dev/null 2>&1 && [[ "$(cat "${active_temp}/result" 2>/dev/null || true)" == ok ]]; then
    doctor_record DKR-009 PASS 'Disposable bind mount supported container-to-host write'
  else
    doctor_record DKR-009 FAIL 'Disposable bind-mount write failed'
  fi
  find "$active_temp" -depth -delete
  active_temp=""

  # The single-quoted program intentionally expands variables inside the disposable container.
  # shellcheck disable=SC2016
  if timeout "$DOCTOR_TIMEOUT_SECONDS" docker run --rm "$probe_image" sh -c 'p=$(mktemp /tmp/probe.XXXXXX) && printf "#!/bin/sh\nexit 0\n" > "$p" && chmod 700 "$p" && "$p"' >/dev/null 2>&1; then
    doctor_record DKR-010 PASS 'Container /tmp supported write, permission change, and execution'
  else
    doctor_record DKR-010 FAIL 'Container /tmp probe failed; cause is not inferred'
  fi

  active_network="devenv-doctor-${DOCTOR_RUN_ID}"
  active_container="devenv-doctor-peer-${DOCTOR_RUN_ID}"
  if docker network create "$active_network" >/dev/null 2>&1 \
    && docker run --detach --name "$active_container" --network "$active_network" "$probe_image" sleep 30 >/dev/null \
    && timeout "$DOCTOR_TIMEOUT_SECONDS" docker run --rm --network "$active_network" "$probe_image" getent hosts "$active_container" >/dev/null 2>&1; then
    doctor_record DKR-011 PASS 'Owned isolated network resolved its disposable peer'
  else
    doctor_record DKR-011 FAIL 'Owned isolated network or DNS probe failed'
  fi
  active_cleanup
  active_container=""
  active_network=""
fi

doctor_finish
