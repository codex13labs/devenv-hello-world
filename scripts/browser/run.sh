#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -Eeuo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly root
readonly project="devenv-e12-browser-${$}"
readonly compose=(docker compose --project-name "${project}" --file "${root}/compose.yml")
readonly playwright_image="mcr.microsoft.com/playwright:v1.64.1-noble@sha256:2f05f8a734509a7b3f26a912639488ee08f58a7b292d14d62271bcff9038768f"
readonly dependencies_volume="${project}-playwright-dependencies"
readonly network="${project}_development"
browser_app_url=''

cleanup() {
  "${compose[@]}" down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker volume rm "${dependencies_volume}" >/dev/null 2>&1 || true
  docker image rm "${project}-dev:latest" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

run_playwright() {
  local phase="$1"
  docker run --rm --init --ipc=host \
    --security-opt=no-new-privileges:true \
    --network "${network}" \
    --env "APP_URL=${browser_app_url}" \
    --env "E2E_PHASE=${phase}" \
    --env HTTP_PROXY= \
    --env HTTPS_PROXY= \
    --env ALL_PROXY= \
    --env http_proxy= \
    --env https_proxy= \
    --env all_proxy= \
    --env NO_PROXY=* \
    --env no_proxy=* \
    --env SCREENSHOT_DIR=/repo/docs/assets/screenshots \
    --volume "${root}:/repo" \
    --volume "${dependencies_volume}:/repo/tests/browser/node_modules" \
    --workdir /repo/tests/browser \
    "${playwright_image}" \
    npx playwright test
}

mkdir -p \
  "${root}/docs/assets/screenshots" \
  "${root}/dist/browser" \
  "${root}/tests/browser/node_modules"
"${compose[@]}" up --detach --build --wait
"${compose[@]}" exec --no-TTY dev pnpm install --frozen-lockfile
"${compose[@]}" exec --detach dev bash -lc \
  'pnpm run dev >/tmp/devenv-e12-browser-app.log 2>&1'

for attempt in $(seq 1 30); do
  if "${compose[@]}" exec --no-TTY dev \
    curl --fail --silent http://127.0.0.1:3000/api/health/ready >/dev/null; then
    break
  fi
  if [[ "${attempt}" == 30 ]]; then
    "${compose[@]}" exec --no-TTY dev \
      sed -n '1,200p' /tmp/devenv-e12-browser-app.log >&2 || true
    exit 1
  fi
  sleep 1
done

dev_container_id="$("${compose[@]}" ps --quiet dev)"
dev_container_ip="$(docker inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "${dev_container_id}")"
if [[ ! "${dev_container_ip}" =~ ^[0-9a-fA-F:.]+$ ]]; then
  printf 'Unable to resolve the isolated application container address.\n' >&2
  exit 1
fi
browser_app_url="http://${dev_container_ip}:3000"

docker volume create "${dependencies_volume}" >/dev/null
docker run --rm --init \
  --security-opt=no-new-privileges:true \
  --volume "${root}:/repo:ro" \
  --volume "${dependencies_volume}:/repo/tests/browser/node_modules" \
  --workdir /repo/tests/browser \
  "${playwright_image}" \
  npm ci --ignore-scripts

run_playwright healthy
"${compose[@]}" stop db
run_playwright outage
"${compose[@]}" start db
for attempt in $(seq 1 30); do
  db_container_id="$("${compose[@]}" ps --quiet db)"
  if [[ "$(docker inspect --format '{{.State.Health.Status}}' "${db_container_id}")" == 'healthy' ]]; then
    break
  fi
  if [[ "${attempt}" == 30 ]]; then
    "${compose[@]}" logs --tail=100 db >&2 || true
    printf 'Database did not recover before the browser-test timeout.\n' >&2
    exit 1
  fi
  sleep 1
done
run_playwright recovery

printf 'Browser acceptance passed; screenshots: %s\n' \
  "${root}/docs/assets/screenshots"
