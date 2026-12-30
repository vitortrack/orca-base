#!/usr/bin/env bash
set -euo pipefail

VERSION=1.4.326
SHA256=d368eac11cdf53ab2a8d184ff9f02f06ccc9f1e319e59fcd631d1e9eb8912f32
URL="https://github.com/stablyai/orca/releases/download/v$VERSION/orca-linux.AppImage"
APP_DIR="$HOME/.local/opt/orca-ide"
APP="$APP_DIR/orca-linux.AppImage"
LAUNCHER="$HOME/.local/share/applications/orca-ide.desktop"
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
BACKUP="$CLAUDE_SETTINGS.before-orca"
COMPOSE_MINIMUM=2.24.0

fail() {
  echo "$1" >&2
  exit 1
}

require() {
  command -v "$1" >/dev/null || fail "Instale $1 antes de continuar."
}

check_system() {
  local system
  system="$(uname -sm)"
  [ "$system" = "Linux x86_64" ] || fail "Este instalador é só para Linux x86_64. Baixe o seu em https://orca.dev/download"
}

check_compose() {
  local version
  version="$(docker compose version --short 2>/dev/null || true)"
  printf '%s\n' "$COMPOSE_MINIMUM" "${version#v}" | sort -VC || fail "Atualize o Docker Compose para $COMPOSE_MINIMUM ou mais novo."
}

download() {
  if [ -f "$APP" ]; then
    echo "Orca já instalado em $APP"
    return
  fi
  mkdir -p "$APP_DIR"
  curl -fL -C - --retry 5 --progress-bar -o "$APP.part" "$URL"
  echo "$SHA256  $APP.part" | sha256sum --check --quiet || fail "Download corrompido. Apague $APP.part e rode de novo."
  chmod +x "$APP.part"
  mv "$APP.part" "$APP"
}

backup_claude_settings() {
  [ -f "$CLAUDE_SETTINGS" ] || return 0
  [ ! -f "$BACKUP" ] || return 0
  cp -p "$CLAUDE_SETTINGS" "$BACKUP"
}

create_launcher() {
  if [ -f "$LAUNCHER" ]; then
    echo "mantido: $LAUNCHER"
    return
  fi
  mkdir -p "$(dirname "$LAUNCHER")"
  cat > "$LAUNCHER" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Orca IDE
Exec=env DO_NOT_TRACK=1 "$APP" %U
Terminal=false
Categories=Development;
DESKTOP
}

check_system
require curl
require git
require jq
require docker
check_compose
download
backup_claude_settings
create_launcher
echo "Pronto. Abra \"Orca IDE\" no menu de aplicativos e siga o README."
