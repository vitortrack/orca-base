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

install_ruby() {
  (cd "$1" && bundle install) || echo "aviso: o bundle install falhou em $1." >&2
}

install_python() {
  local folder="$1"
  python3 -m venv "$folder/.venv" \
    && echo '*' > "$folder/.venv/.gitignore" \
    && "$folder/.venv/bin/pip" install -q -r "$folder/requirements.txt" \
    || echo "aviso: o pip install falhou em $folder." >&2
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

mapfile -t gemfiles < <(git ls-files -- Gemfile '*/Gemfile' ':!*node_modules/*')
for file in "${gemfiles[@]}"; do
  install_ruby "$(dirname "$file")"
done

mapfile -t requirements < <(git ls-files -- requirements.txt '*/requirements.txt' ':!*node_modules/*')
for file in "${requirements[@]}"; do
  install_python "$(dirname "$file")"
done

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
