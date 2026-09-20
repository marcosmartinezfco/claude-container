---
name: spec-apply
description: Implements the tasks of an approved OpenSpec change, keeping tasks.md in sync and committing milestones with conventional commits. Use when the user wants to implement, build, continue, or work through an OpenSpec change already proposed in openspec/changes/.
argument-hint: "[change-id]"
disable-model-invocation: true
allowed-tools: AskUserQuestion, Read, Grep, Glob, Edit, Write, Bash(openspec *), Bash(git status *), Bash(git diff *), Bash(git add *), Bash(git commit *), Bash(git log *), Bash(pre-commit run *), Bash(rg *), Bash(ls *), Bash(uv run *)
---

Implement an approved OpenSpec change. Input: $ARGUMENTS (change-id).

`disable-model-invocation` is set because this writes code and creates commits; the user opts in explicitly. If the repo has its own `openspec-apply-change` skill, follow its `openspec instructions apply` loop and still apply the rules below.

## 1. Select the change
- If no id given: `openspec list --json`, then AskUserQuestion with the active changes as options. Never guess.
- Announce "Implementing <id>".

## 2. Load context
- `openspec instructions apply --change <id> --json` for context files, task list and `progress` (total/complete/remaining); `openspec status --change <id> --json` for artifact completion only.
- If that command is unavailable or its output is incomplete, fall back to reading `openspec/changes/<id>/proposal.md`, `design.md` (if present), `specs/**/spec.md`, and `tasks.md` directly.
- Run `openspec validate <id> --strict`; if it fails, stop and report (use /spec-propose to fix).
- Track the tasks as TODOs.

## 3. Work tasks sequentially
- Keep edits minimal and scoped to the task; favor the simplest implementation.
- Mark `- [x]` in tasks.md only after the task is done and verified (tests pass). Never batch-tick.
- If a task is ambiguous, or implementation reveals a design/spec problem, pause and AskUserQuestion: update artifacts first, or continue. If the spec must change, edit the delta and commit `spec(<id>): ...`.
- Python repos: `uv run` for tests and tools, never pip. Other stacks (e.g. `swift build`/`swift test`): repo-specific test commands are not pre-approved, so a permission prompt is expected; that is fine.

## 4. Commit milestones
- Group tasks into logical commits: `feat(<scope>): ...` or `fix(<scope>): ...` (conventional commits, see references/commit-messages.md).
- Before each commit: `pre-commit run` if `.pre-commit-config.yaml` exists. Run `openspec validate <id> --strict` for commits that touch specs/tasks and for the final feature commit; not needed for every intermediate code commit.
- End messages with the session attribution trailer. Commit only when a task group is complete; do not push unless asked.

## 5. Finish
When all tasks are `- [x]`, summarize what was built and AskUserQuestion whether to run `/spec-archive <id>` now or stop (archive normally happens after merge/deploy).
