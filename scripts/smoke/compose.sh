#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  printf 'Docker server access is required for the Compose smoke test.\n' >&2
  exit 2
fi

run_id="$(date -u +%Y%m%d%H%M%S)-$$"
project="devenv-hw-smoke-${run_id}"
owned_image="${project}-dev"

compose() {
  docker compose --project-name "$project" --file compose.yml "$@"
}

cleanup() {
  compose down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker image rm "$owned_image" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

printf 'Smoke project: %s\n' "$project"
compose up --detach --wait --build db dev
compose exec -T dev task setup
compose exec -T dev task build
compose exec -T --detach dev task start

for _attempt in $(seq 1 30); do
  if compose exec -T dev curl --fail --silent --max-time 2 \
    http://127.0.0.1:3000/api/health/ready >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

hello="$(compose exec -T dev curl --fail --silent --max-time 3 \
  http://127.0.0.1:3000/api/hello)"
ready_code="$(compose exec -T dev curl --silent --output /dev/null \
  --write-out '%{http_code}' --max-time 3 \
  http://127.0.0.1:3000/api/health/ready)"
root_code="$(compose exec -T dev curl --silent --output /dev/null \
  --write-out '%{http_code}' --max-time 3 http://127.0.0.1:3000/)"

jq --exit-status \
  '.greeting == "Hello, Developer!" and .service == "devenv-hello-world"' \
  <<<"$hello" >/dev/null
test "$ready_code" = 200
test "$root_code" = 200

before="$(compose exec -T dev curl --fail --silent \
  http://127.0.0.1:3000/api/counter | jq -r .counter)"
compose exec -T dev curl --fail --silent --request POST \
  http://127.0.0.1:3000/api/counter/increment >/dev/null
after="$(compose exec -T dev curl --fail --silent \
  http://127.0.0.1:3000/api/counter | jq -r .counter)"
test "$after" -eq "$((before + 1))"

printf 'Smoke checks passed: root=%s ready=%s counter=%s->%s\n' \
  "$root_code" "$ready_code" "$before" "$after"
