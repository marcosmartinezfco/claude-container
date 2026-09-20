#!/usr/bin/env bash
# Compare a local file with one file of a gist. Prints a one-word status, never file contents.
# Usage: gist-check.sh <gist-id> <gist-filename> <local-path> [--push]
# Statuses: in-sync | differs | synced | error | manual-only
[[ $# -ge 3 ]] || { echo "usage: gist-check.sh <gist-id> <gist-filename> <local-path> [--push]"; exit 64; }
set -u
id=$1 name=$2 path=${3/#\~/$HOME} push=${4:-}

[[ -f $path ]] || { echo "error: missing local file"; exit 1; }

# ~/.claude.json holds live credentials: the permission classifier hard-blocks agent-run pushes,
# so never even read that gist's content from here. The human syncs it with `!`.
if [[ $(basename "$path") == .claude.json || $name == .claude.json ]]; then
  echo "manual-only"; exit 2
fi

# A gh failure (missing gist or file, auth, network) is an error, never a difference.
if ! remote=$(gh gist view "$id" -f "$name" --raw 2>/dev/null); then
  echo "error: cannot read gist"; exit 1
fi

if [[ $remote == "$(cat "$path")" ]]; then echo "in-sync"; exit 0; fi

if [[ $push != --push ]]; then echo "differs"; exit 0; fi

if gh gist edit "$id" -f "$name" "$path" >/dev/null 2>&1; then echo "synced"; else echo "error: gh gist edit failed"; exit 1; fi
