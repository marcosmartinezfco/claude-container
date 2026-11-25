#!/usr/bin/env bash
# Link ~/.claude/{CLAUDE.md,settings.json,agents,skills} to config/ in this repo.
# Existing files are moved to ~/.claude/backups/install-<timestamp>/ first. Safe to re-run.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
backup="$HOME/.claude/backups/install-$(date +%Y%m%d-%H%M%S)"

for item in CLAUDE.md settings.json agents skills; do
  src="$repo/config/$item" dst="$HOME/.claude/$item"
  [ -e "$src" ] || { echo "missing $src" >&2; exit 1; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "ok      $dst"
    continue
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$backup"
    mv "$dst" "$backup/"
    echo "backup  $dst -> $backup/$item"
  fi
  ln -s "$src" "$dst"
  echo "linked  $dst -> $src"
done
