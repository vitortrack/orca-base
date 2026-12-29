#!/usr/bin/env bash
set -euo pipefail

install_folder() {
  local folder="$1"
  if [ -f "$folder/yarn.lock" ]; then
    yarn --cwd "$folder" install --frozen-lockfile --ignore-engines
    return
  fi
  if [ -f "$folder/package-lock.json" ]; then
    npm ci --no-audit --no-fund --prefix "$folder"
    return
  fi
  if [ -f "$folder/bun.lock" ]; then
    npx --yes bun install --frozen-lockfile --cwd "$folder"
    return
  fi
  echo "sem lock, ignorado: $folder"
}

mise install --yes

mapfile -t manifests < <(git ls-files -- package.json '*/package.json')
[ ${#manifests[@]} -gt 0 ] || exit 0

locks="$(git ls-files -- '*yarn.lock' '*package-lock.json' '*bun.lock')"
if [ -z "$locks" ]; then
  npm install --no-package-lock --no-audit --no-fund --prefix "$(dirname "${manifests[0]}")"
  exit 0
fi

for manifest in "${manifests[@]}"; do
  install_folder "$(dirname "$manifest")"
done
