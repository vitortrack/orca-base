#!/usr/bin/env bash
set -euo pipefail

SHARED="${SHARED_SKILLS:-/opt/skills}"
TARGET="$HOME/.claude/skills"

mkdir -p "$TARGET"
find "$TARGET" -maxdepth 1 -type l -lname "$SHARED/*" -delete

for skill in "$SHARED"/*/SKILL.md; do
  [ -f "$skill" ] || continue
  folder="$(dirname "$skill")"
  name="$(basename "$folder")"
  [ ! -e "$TARGET/$name" ] || continue
  ln -s "$folder" "$TARGET/$name"
done

link_if_missing() {
  [ ! -e "$2" ] || return 0
  mkdir -p "$(dirname "$2")"
  ln -sfn "$1" "$2"
}

link_if_missing "$TARGET" "$HOME/.agents/skills"
link_if_missing "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"

exec "$@"
