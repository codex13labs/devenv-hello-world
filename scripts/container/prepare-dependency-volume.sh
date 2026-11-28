#!/usr/bin/env sh
set -eu

dependency_path=/workspaces/devenv-hello-world/node_modules

install --directory --owner=node --group=node --mode=0755 "$dependency_path"
chown --recursive --no-dereference node:node "$dependency_path"
