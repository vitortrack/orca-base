#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export ORCA_BASE_ENV="$WORK/base.env"

check() {
  local name="$1"
  shift
  "$@" >/dev/null 2>&1 || {
    echo "FALHOU: $name"
    exit 1
  }
  echo "ok: $name"
}

refuses() {
  ! "$@"
}

git init -q "$WORK/new"
"$ROOT/apply.sh" "$WORK/new" >/dev/null
check "cria orca.yaml" cmp "$ROOT/template/orca.yaml" "$WORK/new/orca.yaml"
check "cria .worktreeinclude" cmp "$ROOT/template/.worktreeinclude" "$WORK/new/.worktreeinclude"
check "não mexe no claude local do dev" test ! -e "$WORK/new/.claude"
outside() {
  (cd "$WORK/new" && PATH=/usr/bin:/bin sh -c "$(sed -n 's/^    //p' orca.yaml)")
}
check "orca.yaml não quebra fora do container" outside

check "aponta o compose para o projeto" grep -qx "PROJECT_DIR=$WORK/new" "$ORCA_BASE_ENV"
check "usa só o claude por padrão" grep -qx "AGENTS=claude" "$ORCA_BASE_ENV"
check "protege o .env" test "$(stat -c %a "$ORCA_BASE_ENV")" = 600
check "agente sem bypass e em modo auto" jq -e '.permissions.defaultMode == "auto" and .permissions.disableBypassPermissionsMode == "disable"' "$ROOT/agents/claude-settings.json"
check "compose válido" docker compose --env-file "$ORCA_BASE_ENV" -f "$ROOT/docker-compose.yml" config -q

mkdir -p "$WORK/shared/clean-code" "$WORK/shared/feature" "$WORK/shared/docs" "$WORK/start/.claude/skills/feature"
touch "$WORK/shared/clean-code/SKILL.md" "$WORK/shared/feature/SKILL.md"
start() {
  HOME="$WORK/start" SHARED_SKILLS="$WORK/shared" "$ROOT/start.sh" "$@"
}
check "sobe o comando recebido" test "$(start echo subiu)" = subiu
check "liga a skill compartilhada" test -f "$WORK/start/.claude/skills/clean-code/SKILL.md"
check "não troca a skill da base" test ! -L "$WORK/start/.claude/skills/feature"
check "ignora pasta que não é skill" test ! -e "$WORK/start/.claude/skills/docs"
check "mostra as skills aos outros agentes" test -f "$WORK/start/.agents/skills/clean-code/SKILL.md"
check "mostra as regras ao codex" test "$(readlink "$WORK/start/.codex/AGENTS.md")" = "$WORK/start/.claude/CLAUDE.md"
rm -r "$WORK/shared/clean-code"
start true
check "remove o link da skill apagada" test ! -L "$WORK/start/.claude/skills/clean-code"

for agent in $(cd "$ROOT/agents" && ls -d */); do
  check "agente ${agent%/} tem instalador" test -f "$ROOT/agents/${agent%/}.sh"
done
check "codex sem acesso total" refuses grep -q "danger-full-access\|never" "$ROOT/agents/codex/requirements.toml"
mounts_mcp() {
  MCP_DIR="$1" docker compose --env-file "$ORCA_BASE_ENV" -f "$ROOT/docker-compose.yml" config --format json |
    jq -e --arg source "$2" '.services.orca.volumes[] | select(.target == "/opt/mcp") | .source == $source and .read_only'
}
check "mcp usa a pasta da base por padrão" mounts_mcp "" "$ROOT/mcp"
check "mcp usa a pasta do dev" mounts_mcp "$WORK/new" "$WORK/new"
check "mcp do dev não vai para o git" git -C "$ROOT" check-ignore -q --no-index mcp/meu-mcp/server.mjs
check "opencode sem merge" jq -e '.permission.bash["gh pr merge *"] == "deny"' "$ROOT/agents/opencode/opencode.json"

mkdir "$WORK/bin"
for tool in mise npm yarn npx bundle python3; do
  printf '#!/bin/sh\necho "%s $*" >> "$CALLS"\n' "$tool" > "$WORK/bin/$tool"
  chmod +x "$WORK/bin/$tool"
done
echo 'case "$1" in ci) exit "${LOCK_EXIT:-0}" ;; esac' >> "$WORK/bin/npm"
echo 'case "$*" in *--frozen-lockfile*) exit "${LOCK_EXIT:-0}" ;; esac' >> "$WORK/bin/yarn"
installs() {
  local expected="$1"
  shift
  rm -rf "$WORK/node"
  git init -q "$WORK/node"
  (cd "$WORK/node" && for file in "$@"; do mkdir -p "$(dirname "$file")" && echo '{}' > "$file"; done && git add .)
  : > "$WORK/calls"
  (cd "$WORK/node" && CALLS="$WORK/calls" PATH="$WORK/bin:$PATH" "$ROOT/install-deps.sh")
  [ "$(cut -d' ' -f1,2 "$WORK/calls" | paste -sd,)" = "$expected" ]
}
installs_with_stale_lock() {
  LOCK_EXIT=1 installs "$@"
}
downloads_submodule() {
  git init -q "$WORK/library"
  git -C "$WORK/library" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m inicio
  git init -q "$WORK/with-submodule"
  git -C "$WORK/with-submodule" -c protocol.file.allow=always submodule --quiet add "$WORK/library" lib
  git -C "$WORK/with-submodule" submodule --quiet deinit -f lib
  (cd "$WORK/with-submodule" && GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always \
    CALLS="$WORK/calls" PATH="$WORK/bin:$PATH" "$ROOT/install-deps.sh")
  test -e "$WORK/with-submodule/lib/.git"
}
check "npm com lock usa npm ci" installs "mise install,npm ci" package.json package-lock.json
check "yarn com lock usa yarn" installs "mise install,yarn --cwd" package.json yarn.lock
check "yarn e npm juntos usa yarn" installs "mise install,yarn --cwd" package.json yarn.lock package-lock.json
check "bun com lock usa bun" installs "mise install,npx --yes" package.json bun.lock
check "npm e bun juntos usa npm" installs "mise install,npm ci" package.json bun.lock package-lock.json
check "sem lock usa npm install" installs "mise install,npm install" package.json
check "instala cada pasta" installs "mise install,npm ci,npm ci" package.json api/package.json api/package-lock.json web/package.json web/package-lock.json
check "lock do npm desatualizado usa npm install" installs_with_stale_lock "mise install,npm ci,npm install" package.json package-lock.json
check "lock do yarn desatualizado tenta de novo" installs_with_stale_lock "mise install,yarn --cwd,yarn --cwd" package.json yarn.lock
check "baixa os submódulos" downloads_submodule
check "ignora node_modules versionado" installs "mise install,npm ci" package.json package-lock.json node_modules/x/package.json node_modules/x/yarn.lock
check "ruby usa bundle install" installs "mise install,bundle install" Gemfile
check "python cria o venv" installs "mise install,python3 -m" api/requirements.txt
check "ruby com node instala os dois" installs "mise install,bundle install,npm ci" Gemfile package.json package-lock.json
check "projeto sem node não chama npm" installs "mise install" go.mod

git init -q "$WORK/existing"
echo 'scripts: {}' > "$WORK/existing/orca.yaml"
"$ROOT/apply.sh" "$WORK/existing" >/dev/null
check "não troca o projeto do .env" grep -qx "PROJECT_DIR=$WORK/new" "$ORCA_BASE_ENV"
check "mantém o orca.yaml do projeto" grep -qx 'scripts: {}' "$WORK/existing/orca.yaml"
before="$(find "$WORK/existing" -maxdepth 1 -type f -exec sha256sum {} + | sort)"
"$ROOT/apply.sh" "$WORK/existing" >/dev/null
check "rodar de novo não muda nada" test "$before" = "$(find "$WORK/existing" -maxdepth 1 -type f -exec sha256sum {} + | sort)"
mkdir "$WORK/plain"
check "recusa pasta sem Git" refuses "$ROOT/apply.sh" "$WORK/plain"
check "recusa sem argumento" refuses "$ROOT/apply.sh"

mkdir -p "$WORK/dev/.local/opt/orca-ide" "$WORK/dev/.local/share/applications" "$WORK/dev/.claude" "$WORK/docker"
touch "$WORK/dev/.local/opt/orca-ide/orca-linux.AppImage"
echo 'atalho do dev' > "$WORK/dev/.local/share/applications/orca-ide.desktop"
echo '{"model":"opus"}' > "$WORK/dev/.claude/settings.json"
printf '#!/bin/sh\necho "$COMPOSE_VERSION"\n' > "$WORK/docker/docker"
chmod +x "$WORK/docker/docker"
install_with() {
  COMPOSE_VERSION="$1" HOME="$WORK/dev" PATH="$WORK/docker:/usr/bin:/bin" "$ROOT/install.sh"
}
check "instala sem claude na máquina" install_with v2.24.0
check "aceita compose mais novo" install_with 5.0.2
check "recusa compose antigo" refuses install_with 2.20.3
check "não troca o atalho do dev" grep -qx 'atalho do dev' "$WORK/dev/.local/share/applications/orca-ide.desktop"
check "não troca o orca do dev" test ! -s "$WORK/dev/.local/opt/orca-ide/orca-linux.AppImage"
check "não altera o settings do claude" grep -qx '{"model":"opus"}' "$WORK/dev/.claude/settings.json"
