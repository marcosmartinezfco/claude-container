---
name: gist-sync
description: "Checks Claude Code config files (settings.json, CLAUDE.md, ~/.claude.json) against their GitHub gists and pushes the ones that drifted. Use when the user runs /gist-sync or asks to back up or sync Claude config to gists."
argument-hint: "[check]"
allowed-tools: Bash(bash *scripts/gist-check.sh *), Bash(gh auth status), Bash(wc *), Bash(grep -qiE *), Bash(git -C ~/.claude/skills status *), Bash(git -C ~/.claude/skills remote *), Bash(git -C ~/.claude/skills rev-parse *), AskUserQuestion, Read
disable-model-invocation: true
---

# Gist Sync

Check each tracked Claude config file against its GitHub gist, push the ones that are out of date, report one status per file. This publishes to GitHub, so it only runs when the user invokes it.

Background: wiki `reference/claude-code-permission-classifier.md` (hard-block, hook limits) and `reference/claude-code-plugins.md`. If `$ARGUMENTS` is `check`, never push, only report.

## Tracked files

| Local file | Gist ID | Gist filename | Who pushes |
|------------|---------|---------------|------------|
| `~/.claude/settings.json` | `a1f47875553ce06571f4049c7fc36f53` | `settings.json` | agent |
| `~/.claude/CLAUDE.md` | `3d2a514ef0acb844f8078a33f67960a1` | `CLAUDE.md` | agent |
| `~/.claude.json` | `3330082c4ff6e8873aaa3331fbab580f` | `.claude.json` | **human only** |

## Process

1. `gh auth status`; stop with the error if not authenticated.
2. For each row, run `bash <script>` where `<script>` is `scripts/gist-check.sh` under the skill's base directory (announced when the skill loads): `bash <base>/scripts/gist-check.sh <id> <gist-filename> <local-path>`. Add `--push` only when the file `differs`, not in check mode, and never for `.claude.json`. Rows are independent: run them in parallel and keep going if one errors. The script prints only a status word (`in-sync`, `differs`, `synced`, `error`, `manual-only`), never file contents. `error` (gist unreadable, auth, network) is never treated as a difference and is never pushed. `gh gist view` is deliberately not pre-approved: reading is done only by the script.
3. **First push of a drifted `settings.json`** (it may have grown since the last hook sync): before `--push`, run a pre-push guard `grep -qiE 'key|token|secret|password|AKIA' ~/.claude/settings.json` (exit status only, never print matches; a match means stop and tell the user). Then report only sizes (`wc -l` local file) and ask via AskUserQuestion to confirm the push. Do not dump the diff.
4. `.claude.json`: the script returns `manual-only` without reading the gist. Do NOT push it and do not retry or work around: the auto-mode classifier hard-blocks it (`[Data Exfiltration]`, no user instruction clears it). Tell the user to run it themselves, and if the classifier still blocks it inside the session, in a separate terminal:

   ```
   ! gh gist edit 3330082c4ff6e8873aaa3331fbab580f -f .claude.json ~/.claude.json
   ```

5. Skills directory: see the pending section below.
6. Print the summary table.

| File | Status |
|------|--------|
| `settings.json` | in sync / synced / error |
| `CLAUDE.md` | in sync / synced / error |
| `.claude.json` | manual only: run the `!` command above (sync state not checked by the agent) |
| `skills/` | see below |

## Secrets

Never print, cat, diff-display or quote `~/.claude.json`: it holds live MCP credentials (Obsidian API key etc.). Use only the status-word script for it. `~/.claude/settings.local.json` contains raw AWS credentials and must never be tracked or synced, nor anything under `~/.claude/projects`.

## Auto-sync hook limits

A `PostToolUse` hook on `Write|Edit` in `settings.json` pushes `settings.json` and `CLAUDE.md` when Claude's own Write/Edit tool touches them. It does not fire for Bash-written files or manual edits, which is why this skill exists. Skill files are not covered by the hook.

## Skills directory (PENDING USER APPROVAL: needs new infrastructure)

Gists are flat (no directories), and a skill is a tree (`<name>/SKILL.md`, `references/`, `templates/`, `scripts/`). Recommended mechanism: make `~/.claude/skills` (that directory, not `~/.claude`) a git repository with a private GitHub remote (suggested name `claude-skills`). Sync is then `git add -A && git commit && git push`, history and rollback come free, and no filename flattening is needed. Rejected: one gist per skill (dozens of gists, no directories inside a skill, each needs its own ID in this table) and one flattened gist (`wiki-ingest__references__x.md` names, lossy round-trip, one history for unrelated skills).

Behaviour until the user approves:

- If `git -C ~/.claude/skills rev-parse --git-dir` fails or there is no `origin` remote: report `skills/: not tracked (repo not created)` and stop. Do not run `git init` or `gh repo create` without approval; ask via AskUserQuestion (create private repo `claude-skills` / choose another name / skip).
- Once the repo exists: `git -C ~/.claude/skills status --short`. If clean and up to date with the remote, report `in sync`. If dirty, show the changed file names, ask via AskUserQuestion before committing, then commit with a conventional message (`chore(skills): sync <names>`), pull `--rebase`, and push. Skill files hold no secrets, but scan `git diff --cached` for key-like strings before committing.
- `~/.claude/commands/` is not tracked anywhere. While it still exists it is not added to a gist; it is superseded by `skills/`.
