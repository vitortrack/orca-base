#!/usr/bin/env bash
set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE="$BASE/template"
ENV_FILE="${ORCA_BASE_ENV:-$BASE/.env}"

fail() {
  echo "$1" >&2
  exit 1
}

copy_if_missing() {
  local file="$1"
  if [ -e "$PROJECT/$file" ]; then
    echo "mantido: $file"
    return
  fi
  mkdir -p "$(dirname "$PROJECT/$file")"
  cp "$TEMPLATE/$file" "$PROJECT/$file"
  echo "criado:  $file"
}

configure_compose() {
  if [ -e "$ENV_FILE" ]; then
    echo "mantido: $ENV_FILE"
    grep -qxF "PROJECT_DIR=$PROJECT" "$ENV_FILE" || echo "Outro projeto já está no .env. Para usar os dois, veja \"Adicionar um projeto\" no README."
    return
  fi
  mkdir -p "$BASE/home/.claude/skills"
  [ -e "$BASE/home/.claude/settings.json" ] || cp "$BASE/agents/claude-settings.json" "$BASE/home/.claude/settings.json"
  (umask 077 && : > "$ENV_FILE")
  sed -e "s|^PROJECT_DIR=.*|PROJECT_DIR=$PROJECT|" \
    -e "s|^ORCA_HOME=.*|ORCA_HOME=$BASE/home|" \
    -e "s|^HOST_UID=.*|HOST_UID=$(id -u)|" \
    -e "s|^HOST_GID=.*|HOST_GID=$(id -g)|" \
    -e "s|^GIT_USER_NAME=.*|GIT_USER_NAME=$(git -C "$PROJECT" config user.name || true)|" \
    -e "s|^GIT_USER_EMAIL=.*|GIT_USER_EMAIL=$(git -C "$PROJECT" config user.email || true)|" \
    "$BASE/.env.example" > "$ENV_FILE"
  echo "criado:  $ENV_FILE"
  echo "Falta preencher o GH_TOKEN no .env para os agentes abrirem PR."
}

[ $# -eq 1 ] || fail "Uso: ./apply.sh /caminho/do/projeto"
PROJECT="$(git -C "$1" rev-parse --show-toplevel)" || fail "$1 não é um repositório Git."

copy_if_missing orca.yaml
copy_if_missing .worktreeinclude
configure_compose
