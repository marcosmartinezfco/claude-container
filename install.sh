#!/usr/bin/env bash
# Link this Mac's config to the repo, so a fresh Mac is `./install.sh` away.
# Fresh Mac: `brew bundle` (Brewfile) first, then this script.
# An existing real file is replaced only if it is identical to the repo copy; otherwise the script
# stops and says so (no backup copies are left on the Mac). Safe to re-run.
set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)

# repo path -> Mac path
links=(
  "config/CLAUDE.md:$HOME/.claude/CLAUDE.md"
  "config/settings.json:$HOME/.claude/settings.json"
  "config/agents:$HOME/.claude/agents"
  "config/skills:$HOME/.claude/skills"
  "config/memory:$HOME/.claude/projects/-Users-$(whoami)/memory"
  "config/dotfiles/fish:$HOME/.config/fish"
  "config/dotfiles/gitconfig:$HOME/.gitconfig"
  "config/dotfiles/ssh_config:$HOME/.ssh/config"
)

for pair in "${links[@]}"; do
  src="$repo/${pair%%:*}" dst="${pair#*:}"
  [ -e "$src" ] || { echo "missing $src" >&2; exit 1; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "ok      $dst"
    continue
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ ! -L "$dst" ] && diff -rq -x .DS_Store "$src" "$dst" >/dev/null 2>&1; then
      rm -rf "$dst"
    else
      echo "differs $dst: merge it into $src (or delete it), then re-run" >&2
      exit 1
    fi
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  echo "linked  $dst -> $src"
done
echo "MCP servers: gh gist view 3330082c4ff6e8873aaa3331fbab580f --raw > ~/.claude.json"
