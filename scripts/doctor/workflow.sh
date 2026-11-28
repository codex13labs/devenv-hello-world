#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/doctor/lib/common.sh
source "${script_dir}/lib/common.sh"

if [[ -f /.dockerenv || -f /run/.containerenv ]]; then runtime_context='container'; else runtime_context='host'; fi
doctor_init workflow workflow "$@"
if [[ "$DOCTOR_OUTPUT_EXPLICIT" != true ]]; then export DOCTOR_OUTPUT="dist/doctor/workflow-${runtime_context}.json"; fi

probe_dir=""
cleanup_workflow() {
  if [[ -n "$probe_dir" && -d "$probe_dir" ]]; then find "$probe_dir" -depth -delete; fi
  doctor_cleanup
}
trap cleanup_workflow EXIT INT TERM

if git -C "$DOCTOR_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then doctor_record WF-001 PASS 'Current project is a valid Git worktree'; else doctor_record WF-001 FAIL 'Current project is not a valid Git worktree'; fi

remote_count="$(git -C "$DOCTOR_ROOT" remote 2>/dev/null | wc -l)"
if ((remote_count > 0)); then doctor_record WF-002 PASS "${remote_count} remote name(s) configured"; else doctor_record WF-002 FAIL 'No Git remote is configured'; fi

origin_url="$(git -C "$DOCTOR_ROOT" remote get-url origin 2>/dev/null || true)"
if [[ "$DOCTOR_OFFLINE" == true ]]; then
  doctor_record WF-003 SKIP 'Offline mode suppresses remote read access'
elif [[ -n "$origin_url" ]] && timeout "$DOCTOR_TIMEOUT_SECONDS" git ls-remote origin >/dev/null 2>&1; then
  doctor_record WF-003 PASS 'Origin remote is readable'
else
  doctor_record WF-003 FAIL 'Origin remote read access failed or timed out'
fi

probe_dir="$(mktemp -d "${TMPDIR:-/tmp}/devenv-workflow-probe.XXXXXX")"
git -C "$probe_dir" init --quiet --initial-branch=main
git -C "$probe_dir" config user.name "$(git config --get user.name 2>/dev/null || printf 'Doctor Probe')"
git -C "$probe_dir" config user.email "$(git config --get user.email 2>/dev/null || printf 'doctor@example.invalid')"
if git -C "$probe_dir" switch --quiet --create doctor-probe; then doctor_record WF-004 PASS 'Disposable branch was created outside the live repository'; else doctor_record WF-004 ERROR 'Disposable branch creation failed'; fi
if git -C "$probe_dir" commit --allow-empty --quiet -m 'test: create disposable workflow commit'; then doctor_record WF-005 PASS 'Disposable commit was created outside the live repository'; else doctor_record WF-005 ERROR 'Disposable commit creation failed'; fi

signing_key="$(git config --get user.signingkey 2>/dev/null || true)"
public_key="${signing_key#key::}"
principal="$(git config --get user.email 2>/dev/null || true)"
if [[ "$(git config --get gpg.format 2>/dev/null || true)" == ssh && -n "$signing_key" && -n "$principal" ]]; then
  printf '%s %s\n' "$principal" "$public_key" >"$probe_dir/allowed_signers"
  git -C "$probe_dir" config gpg.format ssh
  git -C "$probe_dir" config user.signingkey "$signing_key"
  git -C "$probe_dir" config gpg.ssh.allowedSignersFile "$probe_dir/allowed_signers"
  if timeout "$DOCTOR_TIMEOUT_SECONDS" git -C "$probe_dir" commit -S --allow-empty --quiet -m 'test: sign disposable workflow commit'; then
    doctor_record WF-006 PASS 'Disposable signed commit was created with the configured identity'
    if git -C "$probe_dir" verify-commit HEAD >/dev/null 2>&1; then doctor_record WF-007 PASS 'Disposable signature verified cryptographically'; else doctor_record WF-007 FAIL 'Disposable signature verification failed'; fi
  else
    doctor_record WF-006 FAIL 'Disposable signing failed or timed out'
    doctor_record WF-007 SKIP 'Signed commit prerequisite failed'
  fi
else
  doctor_record WF-006 FAIL 'SSH signing configuration is incomplete'
  doctor_record WF-007 SKIP 'SSH signing configuration prerequisite failed'
fi

if [[ "$DOCTOR_ACTIVE" != true ]]; then
  doctor_record WF-008 SKIP 'Push dry run requires explicit --active'
elif [[ "$DOCTOR_OFFLINE" == true ]]; then
  doctor_record WF-008 SKIP 'Offline mode suppresses push dry run'
elif [[ -n "$origin_url" ]]; then
  git -C "$probe_dir" remote add origin "$origin_url"
  dry_ref="refs/heads/doctor-dry-run-${DOCTOR_RUN_ID}"
  if timeout "$DOCTOR_TIMEOUT_SECONDS" git -C "$probe_dir" push --dry-run origin "HEAD:${dry_ref}" >/dev/null 2>&1; then
    doctor_record WF-008 PASS 'Explicit push dry run was accepted; no ref was published'
  else
    doctor_record WF-008 WARN 'Push dry run was rejected; this does not modify the remote'
  fi
else
  doctor_record WF-008 SKIP 'Origin remote prerequisite failed'
fi
doctor_record WF-009 MANUAL 'A maintainer must separately perform an authorized push and inspect GitHub Verified status'

find "$probe_dir" -depth -delete
probe_dir=""
doctor_finish
