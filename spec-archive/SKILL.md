---
name: spec-archive
description: Archives a completed, deployed OpenSpec change by merging its spec deltas into openspec/specs and moving it to changes/archive, then verifies the specs reached main. Invoke explicitly as /spec-archive to finalize an implemented OpenSpec change.
argument-hint: "[change-id]"
disable-model-invocation: true
allowed-tools: AskUserQuestion, Read, Grep, Glob, Edit, Bash(openspec *), Bash(printf *), Bash(sleep *), Bash(git status *), Bash(git diff *), Bash(git fetch *), Bash(git log *), Bash(git add openspec/*), Bash(git commit *), Bash(git branch *), Bash(pre-commit run *), Bash(ls *)
---

Archive an OpenSpec change. Input: $ARGUMENTS (change-id).

`disable-model-invocation` is set: archiving rewrites canonical specs and produces commits that may need to land on main. Explicit user invocation only.

HARD RULES (from ~/.claude/CLAUDE.md):
- NEVER pass `-y` / `--yes`. NEVER pass `--skip-specs`. NEVER pass `--no-validate`.
- Specs MUST merge into `openspec/specs/`.
- Review warnings interactively (through the user); fix them all before archiving.

Full checklist: references/archive-preflight.md. Commit table: references/commit-messages.md.

## 1. Identify the change
Use $ARGUMENTS; otherwise `openspec list` and AskUserQuestion with candidates (never guess). Stop if it is missing or already archived. If the repo has its own `openspec-archive-change` skill, its flow may supply mechanics, but never its shortcuts where they conflict with the hard rules.

## 2. Pre-flight
- `openspec validate <id> --strict` must be clean (no errors, no warnings).
- Task counts: `openspec instructions apply --change <id> --json` and read `progress` (or grep `- \[ \]` in tasks.md). If tasks remain, AskUserQuestion: stop, or continue with the incomplete list stated explicitly.
- Compare the spec deltas to what was actually built. If reality differs (discoveries, exclusions, corrections), update the delta first and commit `spec(<id>): ...`.
- Confirm the implementation is merged/deployed as the user expects (`git log`, current branch).

## 3. Archive (answer the prompts only after user approval)
The Bash tool has no TTY, so a bare `openspec archive <id>` dies at its first prompt ("User force closed the prompt"). Drive it like this:
1. Dry run: `openspec archive <id> </dev/null`. It aborts at the first prompt and changes nothing; the output shows the prompt text (e.g. "1 incomplete task(s) found. Continue?" or "Proceed with spec updates?").
2. Relay that prompt, plus the spec changes it lists, to the user with AskUserQuestion.
3. On approval, answer that prompt: `printf 'y\n' | openspec archive <id>`. Prompts are read one at a time, so if a second prompt appears, the run aborts there again with nothing applied. Relay it, get approval, then supply one delayed `y` per approved prompt: `(printf 'y\n'; sleep 1; printf 'y\n') | openspec archive <id>`. Never pre-supply answers to prompts the user has not seen.
4. On a "no" answer, stop.

This is answering the interactive prompts after explicit user approval. It is NOT `--yes`, which skips the review and stays banned. If the piped forms are not auto-allowed, the resulting permission prompt is expected.

## 4. Review the outcome
- `git status` and `git diff` on `openspec/specs/`: ADDED/MODIFIED/REMOVED requirements match what was built; `openspec/changes/archive/YYYY-MM-DD-<id>/` exists.
- `openspec validate --specs --strict` (or `--all --strict`).

## 5. Commit
`pre-commit run` if configured, then commit `archive(<id>): completed` with the session attribution trailer, staging `openspec/`.

## 6. Verify specs reach main
Archive commits can get stranded off main (seen in iptv: `add-repo-contribution-workflow`, `expand-channel-sources-and-epg`).
- `git fetch origin`, then `git diff origin/main -- openspec/specs`.
- Empty diff means the specs landed. A non-empty diff means the archive commit is not on main yet: tell the user it needs to go through a PR. Do not push or open a PR without asking (AskUserQuestion).
