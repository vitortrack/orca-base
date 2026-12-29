#!/usr/bin/env bash
set -euo pipefail

warn_lock() {
  echo "aviso: a instalação pelo lock falhou em $1. Tentando sem exigir o lock exato e sem alterá-lo." >&2
}

install_yarn() {
  local folder="$1"
  yarn --cwd "$folder" install --frozen-lockfile --ignore-engines && return
  warn_lock "$folder"
  yarn --cwd "$folder" install --pure-lockfile --ignore-engines
}

install_npm() {
  local folder="$1"
  npm ci --no-audit --no-fund --prefix "$folder" && return
  warn_lock "$folder"
  npm install --no-save --no-audit --no-fund --prefix "$folder"
}

install_folder() {
  local folder="$1"
  if [ -f "$folder/yarn.lock" ]; then
    install_yarn "$folder"
    return
  fi
  if [ -f "$folder/package-lock.json" ]; then
    install_npm "$folder"
    return
  fi
  if [ -f "$folder/bun.lock" ]; then
    npx --yes bun install --frozen-lockfile --cwd "$folder"
    return
  fi
  echo "sem lock, ignorado: $folder"
}

if [ -f .gitmodules ]; then
  git submodule update --init --recursive
fi

mise install --yes

mapfile -t manifests < <(git ls-files -- package.json '*/package.json' ':!*node_modules/*')
[ ${#manifests[@]} -gt 0 ] || exit 0

locks="$(git ls-files -- '*yarn.lock' '*package-lock.json' '*bun.lock' ':!*node_modules/*')"
if [ -z "$locks" ]; then
  npm install --no-package-lock --no-audit --no-fund --prefix "$(dirname "${manifests[0]}")"
  exit 0
fi

for manifest in "${manifests[@]}"; do
  install_folder "$(dirname "$manifest")"
done
