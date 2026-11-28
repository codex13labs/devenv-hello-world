#!/usr/bin/env bash

DOCTOR_VERSION="0.1.0"
DOCTOR_SCHEMA_VERSION="1.0.0"
DOCTOR_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
DOCTOR_CATALOG="${DOCTOR_ROOT}/scripts/doctor/catalog/checks.json"
DOCTOR_TIMEOUT_SECONDS="${DOCTOR_TIMEOUT_SECONDS:-8}"

doctor_sanitize() {
  sed -E \
    -e 's#(https?://)[^/@[:space:]]+@#\1<redacted>@#g' \
    -e 's#[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}#<redacted-email>#g' \
    -e 's#(/home|/Users)/[^/[:space:]]+#\1/<user>#g' \
    -e 's#([A-Za-z]:\\Users\\)[^\\[:space:]]+#\1<user>#g' \
    -e 's#(token|password|secret|authorization)([=:][[:space:]]*)[^[:space:]]+#\1\2<redacted>#Ig' \
    -e 's#(gh[pousr]_[A-Za-z0-9_]{8})[A-Za-z0-9_]+#\1<redacted>#g' \
    | head -c 600
}

doctor_usage() {
  cat <<'EOF'
Usage: doctor-script [--strict] [--offline] [--active] [--json]
                     [--profile NAME] [--output PATH]

  --strict        Treat warnings as an unsuccessful environment result.
  --offline       Do not execute network checks; report them as incomplete.
  --active        Run explicitly disposable container/network probes.
  --json          Print the final JSON report to stdout after readable output.
  --profile NAME  Override the detected diagnostic profile.
  --output PATH   Write the sanitized JSON report to this project-relative path.
EOF
}

doctor_init() {
  DOCTOR_CONTEXT="$1"
  DOCTOR_PROFILE="$2"
  shift 2

  DOCTOR_STRICT=false
  DOCTOR_OFFLINE=false
  DOCTOR_ACTIVE=false
  DOCTOR_PRINT_JSON=false
  DOCTOR_OUTPUT="dist/doctor/${DOCTOR_CONTEXT}.json"
  DOCTOR_OUTPUT_EXPLICIT=false

  while (($#)); do
    case "$1" in
      --strict) DOCTOR_STRICT=true ;;
      --offline) DOCTOR_OFFLINE=true ;;
      --active) DOCTOR_ACTIVE=true ;;
      --json) DOCTOR_PRINT_JSON=true ;;
      --profile)
        shift
        (($#)) || { doctor_usage >&2; return 3; }
        DOCTOR_PROFILE="$1"
        ;;
      --output)
        shift
        (($#)) || { doctor_usage >&2; return 3; }
        case "$1" in
          /*|*..*) printf 'Output must be a project-relative path without ..\n' >&2; return 3 ;;
        esac
        DOCTOR_OUTPUT="$1"
        DOCTOR_OUTPUT_EXPLICIT=true
        ;;
      --help|-h) doctor_usage; exit 0 ;;
      *) printf 'Unknown argument: %s\n' "$1" >&2; doctor_usage >&2; return 3 ;;
    esac
    shift
  done

  if ! command -v jq >/dev/null 2>&1; then
    printf 'jq is required to produce valid Doctor reports.\n' >&2
    return 2
  fi
  if ! jq -e '.schemaVersion and (.checks | type == "array")' "$DOCTOR_CATALOG" >/dev/null; then
    printf 'Doctor check catalog is missing or malformed.\n' >&2
    return 2
  fi

  DOCTOR_RESULTS="$(mktemp "${TMPDIR:-/tmp}/devenv-doctor-results.XXXXXX")"
  DOCTOR_REPORT_TMP="$(mktemp "${TMPDIR:-/tmp}/devenv-doctor-report.XXXXXX")"
  DOCTOR_RUN_ID="$(date -u +%Y%m%d%H%M%S)-$$-${DOCTOR_CONTEXT}"
  export DOCTOR_CONTEXT DOCTOR_PROFILE DOCTOR_STRICT DOCTOR_OFFLINE DOCTOR_ACTIVE
  export DOCTOR_PRINT_JSON DOCTOR_OUTPUT DOCTOR_OUTPUT_EXPLICIT DOCTOR_RUN_ID
  trap doctor_cleanup EXIT INT TERM

  printf 'DevEnv Doctor %s · context=%s · profile=%s\n' \
    "$DOCTOR_VERSION" "$DOCTOR_CONTEXT" "$DOCTOR_PROFILE"
}

doctor_cleanup() {
  if [[ -n "${DOCTOR_RESULTS:-}" && -f "$DOCTOR_RESULTS" ]]; then unlink "$DOCTOR_RESULTS"; fi
  if [[ -n "${DOCTOR_REPORT_TMP:-}" && -f "$DOCTOR_REPORT_TMP" ]]; then unlink "$DOCTOR_REPORT_TMP"; fi
}

doctor_catalog_value() {
  local id="$1" expression="$2"
  jq -r --arg id "$id" ".checks[] | select(.id == \$id) | ${expression}" "$DOCTOR_CATALOG"
}

doctor_record() {
  local id="$1" status="$2" evidence="$3" duration_ms="${4:-0}"
  local required remediation sanitized

  if ! jq -e --arg id "$id" '.checks[] | select(.id == $id)' "$DOCTOR_CATALOG" >/dev/null; then
    printf 'Unknown diagnostic identifier: %s\n' "$id" >&2
    return 2
  fi
  case "$status" in PASS|FAIL|WARN|SKIP|MANUAL|N/A|ERROR) ;; *) return 2 ;; esac

  required="$(doctor_catalog_value "$id" '.required')"
  remediation="$(doctor_catalog_value "$id" '.remediation')"
  sanitized="$(printf '%s' "$evidence" | doctor_sanitize)"

  jq -cn \
    --arg id "$id" \
    --arg status "$status" \
    --argjson required "$required" \
    --arg evidence "$sanitized" \
    --arg remediation "$remediation" \
    --argjson durationMs "$duration_ms" \
    '{id:$id,status:$status,required:$required,evidence:$evidence,remediation:$remediation,durationMs:$durationMs}' \
    >>"$DOCTOR_RESULTS"

  printf '%-8s %-7s %s\n' "$id" "$status" "$sanitized"
  if [[ "$status" =~ ^(FAIL|ERROR|WARN|MANUAL)$ ]]; then
    printf '         Fix: %s\n' "$remediation"
  fi
}

doctor_has_status() {
  local id="$1" expected="$2"
  jq -s -e --arg id "$id" --arg expected "$expected" \
    'any(.[]; .id == $id and .status == $expected)' "$DOCTOR_RESULTS" >/dev/null
}

doctor_finish() {
  local revision timestamp engine exit_code incomplete_count failure_count warning_count
  revision="$(git -C "$DOCTOR_ROOT" rev-parse HEAD 2>/dev/null || true)"
  timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  engine="${DOCTOR_ENGINE:-}"

  incomplete_count="$(jq -s '[.[] | select(.required and (.status == "ERROR" or .status == "SKIP" or .status == "MANUAL"))] | length' "$DOCTOR_RESULTS")"
  failure_count="$(jq -s '[.[] | select(.required and .status == "FAIL")] | length' "$DOCTOR_RESULTS")"
  warning_count="$(jq -s '[.[] | select(.status == "WARN")] | length' "$DOCTOR_RESULTS")"

  if ((incomplete_count > 0)); then
    exit_code=2
  elif ((failure_count > 0)); then
    exit_code=1
  elif [[ "$DOCTOR_STRICT" == true ]] && ((warning_count > 0)); then
    exit_code=1
  else
    exit_code=0
  fi

  jq -s \
    --arg schemaVersion "$DOCTOR_SCHEMA_VERSION" \
    --arg toolVersion "$DOCTOR_VERSION" \
    --arg runId "$DOCTOR_RUN_ID" \
    --arg timestamp "$timestamp" \
    --arg revision "$revision" \
    --arg context "$DOCTOR_CONTEXT" \
    --arg profile "$DOCTOR_PROFILE" \
    --arg engine "$engine" \
    --argjson exitCode "$exit_code" \
    '{schemaVersion:$schemaVersion,toolVersion:$toolVersion,runId:$runId,timestamp:$timestamp,
      repoRevision:(if $revision == "" then null else $revision end),context:$context,profile:$profile,
      engine:(if $engine == "" then null else $engine end),checks:.,
      summary:{total:length,PASS:map(select(.status=="PASS"))|length,FAIL:map(select(.status=="FAIL"))|length,
        WARN:map(select(.status=="WARN"))|length,SKIP:map(select(.status=="SKIP"))|length,
        MANUAL:map(select(.status=="MANUAL"))|length,"N/A":map(select(.status=="N/A"))|length,
        ERROR:map(select(.status=="ERROR"))|length},exitCode:$exitCode}' \
    "$DOCTOR_RESULTS" >"$DOCTOR_REPORT_TMP"

  mkdir -p "${DOCTOR_ROOT}/$(dirname "$DOCTOR_OUTPUT")"
  cp "$DOCTOR_REPORT_TMP" "${DOCTOR_ROOT}/${DOCTOR_OUTPUT}"
  printf 'Report: %s (exit %s)\n' "$DOCTOR_OUTPUT" "$exit_code"
  if [[ "$DOCTOR_PRINT_JSON" == true ]]; then cat "$DOCTOR_REPORT_TMP"; fi

  trap - EXIT INT TERM
  doctor_cleanup
  return "$exit_code"
}
