#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/doctor/lib/common.sh
source "${script_dir}/lib/common.sh"

doctor_init container container "$@"

if [[ -f /.dockerenv || -f /run/.containerenv ]]; then doctor_record CNT-001 PASS 'Container marker detected'; else doctor_record CNT-001 FAIL 'Container marker is absent'; fi
if [[ "$(id -u)" -ne 0 ]]; then doctor_record CNT-002 PASS "Non-root UID $(id -u)"; else doctor_record CNT-002 FAIL 'Container process runs as root'; fi

expected_workspace='/workspaces/devenv-hello-world'
if [[ "$DOCTOR_ROOT" == "$expected_workspace" ]]; then doctor_record CNT-003 PASS 'Expected workspace path is active'; else doctor_record CNT-003 FAIL 'Repository is not mounted at the expected workspace path'; fi

workspace_probe="${DOCTOR_ROOT}/.doctor-container-write-$$"
if (umask 077 && : >"$workspace_probe") 2>/dev/null; then unlink "$workspace_probe"; doctor_record CNT-004 PASS 'Workspace write probe succeeded'; else doctor_record CNT-004 FAIL 'Workspace write probe failed'; fi

temp_probe="$(mktemp "${TMPDIR:-/tmp}/devenv-container-temp.XXXXXX" 2>/dev/null || true)"
if [[ -n "$temp_probe" && -f "$temp_probe" ]]; then printf ok >"$temp_probe"; unlink "$temp_probe"; doctor_record CNT-005 PASS 'Temporary file creation and removal succeeded'; else doctor_record CNT-005 FAIL 'Temporary file creation failed'; fi

workspace_owner="$(stat --format=%u "$DOCTOR_ROOT" 2>/dev/null || true)"
if [[ "$workspace_owner" == "$(id -u)" ]]; then doctor_record CNT-006 PASS 'Workspace owner matches the remote user'; else doctor_record CNT-006 WARN 'Workspace ownership differs; successful write access was evaluated separately'; fi

missing_tools=()
for tool in git ssh node pnpm task curl jq mysql nc; do command -v "$tool" >/dev/null 2>&1 || missing_tools+=("$tool"); done
if ((${#missing_tools[@]} == 0)); then doctor_record CNT-007 PASS 'All required container tools are available'; else doctor_record CNT-007 FAIL "Missing tools: ${missing_tools[*]}"; fi

if grep -q $'\r' "$DOCTOR_ROOT/scripts/doctor/container.sh"; then doctor_record CNT-008 FAIL 'Shell fixture contains CRLF line endings'; else doctor_record CNT-008 PASS 'Shell fixture uses LF line endings'; fi
if ip route show default >/dev/null 2>&1; then doctor_record CNT-009 PASS 'Container has a default development network route'; else doctor_record CNT-009 FAIL 'Container default network route is absent'; fi
if getent hosts db >/dev/null 2>&1; then doctor_record CNT-010 PASS 'Database service name resolves'; else doctor_record CNT-010 FAIL 'Database service name does not resolve'; fi
if timeout "$DOCTOR_TIMEOUT_SECONDS" nc -z db 3306 >/dev/null 2>&1; then doctor_record CNT-011 PASS 'Database TCP port is reachable'; else doctor_record CNT-011 FAIL 'Database TCP port is unreachable'; fi

node_version="$(node --version 2>/dev/null || true)"
if [[ "$node_version" == v26.* ]]; then doctor_record RTM-001 PASS "Node.js ${node_version}"; else doctor_record RTM-001 FAIL "Expected Node.js 26, found ${node_version:-missing}"; fi
pnpm_version="$(pnpm --version 2>/dev/null || true)"
if [[ "$pnpm_version" == 12.23.0 ]]; then doctor_record RTM-002 PASS "pnpm ${pnpm_version}"; else doctor_record RTM-002 FAIL "Expected pnpm 12.23.0, found ${pnpm_version:-missing}"; fi
if [[ -x "$DOCTOR_ROOT/node_modules/.bin/tsc" ]]; then doctor_record RTM-003 PASS "$("$DOCTOR_ROOT/node_modules/.bin/tsc" --version)"; else doctor_record RTM-003 FAIL 'Project TypeScript executable is unavailable'; fi
if command -v task >/dev/null 2>&1; then doctor_record RTM-004 PASS "Task $(task --version | head -n 1)"; else doctor_record RTM-004 FAIL 'Task is unavailable'; fi
if pnpm --dir "$DOCTOR_ROOT" install --frozen-lockfile --offline >/dev/null 2>&1; then doctor_record RTM-005 PASS 'Frozen dependency graph is present in the local store'; else doctor_record RTM-005 FAIL 'Frozen offline dependency verification failed'; fi

if command -v git >/dev/null 2>&1; then doctor_record GIT-101 PASS "$(git --version)"; else doctor_record GIT-101 FAIL 'Git is unavailable'; fi
if git -C "$DOCTOR_ROOT" rev-parse --git-dir >/dev/null 2>&1 && git -C "$DOCTOR_ROOT" rev-parse --git-common-dir >/dev/null 2>&1; then doctor_record GIT-102 PASS 'Git directory and common worktree metadata are accessible'; else doctor_record GIT-102 FAIL 'Git worktree metadata is unavailable'; fi
if [[ -n "$(git config --get user.name || true)" && -n "$(git config --get user.email || true)" ]]; then doctor_record GIT-103 PASS 'Git author identity is available in the container'; else doctor_record GIT-103 FAIL 'Git author identity is incomplete in the container'; fi
if [[ "$(git config --get gpg.format || true)" == ssh && -n "$(git config --get user.signingkey || true)" ]]; then doctor_record GIT-104 PASS 'SSH signing format and public identity are available'; else doctor_record GIT-104 FAIL 'SSH signing configuration is incomplete'; fi

agent_ready=false
if [[ -n "${SSH_AUTH_SOCK:-}" ]] && timeout "$DOCTOR_TIMEOUT_SECONDS" ssh-add -l >/dev/null 2>&1; then agent_ready=true; doctor_record SSH-101 PASS 'Forwarded SSH agent is reachable'; else doctor_record SSH-101 MANUAL 'No forwarded SSH agent was established in this container session'; fi
if [[ "$agent_ready" == true ]]; then doctor_record SSH-102 PASS 'At least one authentication identity is available'; else doctor_record SSH-102 SKIP 'Forwarded agent prerequisite failed'; fi

signing_key="$(git config --get user.signingkey 2>/dev/null || true)"
public_key="${signing_key#key::}"
signing_fingerprint="$(printf '%s\n' "$public_key" | ssh-keygen -lf - 2>/dev/null | awk '{print $2}' || true)"
if [[ "$agent_ready" == true && -n "$signing_fingerprint" ]] && ssh-add -l 2>/dev/null | grep -Fq "$signing_fingerprint"; then
  doctor_record SSH-103 PASS 'Configured signing identity is loaded in the forwarded agent'
else
  doctor_record SSH-103 FAIL 'Configured signing identity is not available through the agent'
fi

if [[ "$agent_ready" != true ]]; then
  doctor_record SSH-104 SKIP 'Forwarded agent prerequisite failed'
elif [[ "$DOCTOR_OFFLINE" == true ]]; then
  doctor_record SSH-104 SKIP 'Offline mode suppresses GitHub authentication'
else
  set +e
  auth_result="$(timeout "$DOCTOR_TIMEOUT_SECONDS" ssh -T git@github.com 2>&1)"
  auth_code=$?
  set -e
  if grep -q 'successfully authenticated' <<<"$auth_result"; then doctor_record SSH-104 PASS "GitHub returned its expected banner (SSH exit ${auth_code})"; else doctor_record SSH-104 WARN "GitHub authentication was not established (SSH exit ${auth_code})"; fi
fi

probe_dir=""
if doctor_has_status SSH-103 PASS; then
  probe_dir="$(mktemp -d "${TMPDIR:-/tmp}/devenv-signing-probe.XXXXXX")"
  principal="$(git config --get user.email)"
  printf '%s %s\n' "$principal" "$public_key" >"$probe_dir/allowed_signers"
  git -C "$probe_dir" init --quiet --initial-branch=main
  git -C "$probe_dir" config user.name "$(git config --get user.name)"
  git -C "$probe_dir" config user.email "$principal"
  git -C "$probe_dir" config gpg.format ssh
  git -C "$probe_dir" config user.signingkey "$signing_key"
  git -C "$probe_dir" config gpg.ssh.allowedSignersFile "$probe_dir/allowed_signers"
  if timeout "$DOCTOR_TIMEOUT_SECONDS" git -C "$probe_dir" commit -S --allow-empty --quiet -m 'test: probe container signing'; then
    doctor_record SSH-105 PASS 'Disposable SSH-signed commit was created'
    if git -C "$probe_dir" verify-commit HEAD >/dev/null 2>&1; then doctor_record SSH-106 PASS 'Disposable commit verified against the configured public identity'; else doctor_record SSH-106 FAIL 'Disposable signature did not verify'; fi
  else
    doctor_record SSH-105 FAIL 'Disposable SSH signing operation failed or timed out'
    doctor_record SSH-106 SKIP 'Signing operation prerequisite failed'
  fi
  find "$probe_dir" -depth -delete
else
  doctor_record SSH-105 SKIP 'Signing identity prerequisite failed'
  doctor_record SSH-106 SKIP 'Signing identity prerequisite failed'
fi

if [[ -n "${DATABASE_HOST:-}" && -n "${DATABASE_USER:-}" && -n "${DATABASE_PASSWORD:-}" ]]; then
  export MYSQL_PWD="$DATABASE_PASSWORD"
  mysql_base=(--host="$DATABASE_HOST" --port="${DATABASE_PORT:-3306}" --user="$DATABASE_USER" --database="${DATABASE_NAME:-devenv_hello}" --batch --skip-column-names --connect-timeout=3)
  if timeout "$DOCTOR_TIMEOUT_SECONDS" mysql "${mysql_base[@]}" --execute='SELECT 1' >/dev/null 2>&1; then
    doctor_record DB-001 PASS 'Authenticated database connection succeeded'
    doctor_record DB-002 PASS 'SELECT 1 completed'
    table_count="$(timeout "$DOCTOR_TIMEOUT_SECONDS" mysql "${mysql_base[@]}" --execute="SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = 'counters'" 2>/dev/null || true)"
    if [[ "$table_count" == 1 ]]; then doctor_record DB-003 PASS 'Expected counters table exists'; else doctor_record DB-003 FAIL 'Expected counters table is absent'; fi
  else
    doctor_record DB-001 FAIL 'Authenticated database connection failed'
    doctor_record DB-002 SKIP 'Database connection prerequisite failed'
    doctor_record DB-003 SKIP 'Database connection prerequisite failed'
  fi
  unset MYSQL_PWD
else
  doctor_record DB-001 FAIL 'Container database configuration is incomplete'
  doctor_record DB-002 SKIP 'Database configuration prerequisite failed'
  doctor_record DB-003 SKIP 'Database configuration prerequisite failed'
fi

doctor_finish
