---
name: spec-propose
description: Staged, commit-per-stage OpenSpec proposal per the user's global convention, scaffolding a change with the CLI, drafting proposal, design, spec deltas and tasks, validating strictly, and committing at each stage. Invoke explicitly as /spec-propose for a new OpenSpec change.
argument-hint: "[change description or verb-led change-id]"
disable-model-invocation: true
allowed-tools: AskUserQuestion, Read, Grep, Glob, Edit, Write, Bash(openspec *), Bash(git status *), Bash(git diff *), Bash(git add openspec/changes/*), Bash(git commit *), Bash(git log *), Bash(pre-commit run *), Bash(rg *), Bash(ls *)
---

Propose an OpenSpec change. Design documents only: never write implementation code at this stage.

Input: $ARGUMENTS (description or change-id; if empty, ask with AskUserQuestion).

This skill layers the user's CLAUDE.md rules (CLI scaffolding, strict validation, staged commits) over whatever the repo provides. If the repo has its own `openspec-propose` skill (`.claude/skills/openspec-propose/`), follow its artifact-generation loop (`openspec status` / `openspec instructions`) and still apply every rule below.

## 1. Ground the proposal
- If there is no `openspec/` directory, stop and ask with AskUserQuestion whether to run `openspec init . --tools claude`. Never hand-create it.
- Run `ls openspec`, `openspec list`, `openspec list --specs`. Read `openspec/config.yaml` and/or `openspec/project.md` if present (either may be absent; iptv has config.yaml only). Do not reference `openspec/AGENTS.md` (absent in CLI 1.x).
- Search existing requirements: `rg -n "Requirement:|Scenario:" openspec/specs`, and the code/docs the change touches.
- If anything is vague or ambiguous, ask with AskUserQuestion (structured options) before creating files. Never ask inline text questions.

## 2. Scaffold (CLI only)
- Pick a unique verb-led kebab-case id (e.g. `add-epg-sources`). Confirm with AskUserQuestion if several reasonable names exist.
- `openspec new change <id>`. NEVER `mkdir` or hand-create anything under `openspec/`.
- Commit the scaffold: `proposal(<id>): initial draft` (see references/commit-messages.md). Run pre-commit first if configured, but not strict validation: it cannot pass until a spec delta exists. Use `openspec status --change <id>`.

## 3. Artifacts
Check `openspec status --change <id> --json` for the schema's artifact list and dependencies, and `openspec instructions <artifact> --change <id> --json` for per-artifact guidance. Typical set:
- `proposal.md`: why, what changes, impact.
- `design.md`: only when the change spans systems, introduces a pattern, or needs trade-off discussion.
- `specs/<capability>/spec.md`: deltas, one folder per capability. Follow references/spec-delta-guide.md (every requirement needs at least one `#### Scenario:`).
- `tasks.md`: ordered, small, verifiable checkboxes `- [ ] 1.1 ...`, including tests/validation, marking dependencies and parallel work.

## 4. Validate and commit, per stage
Before EVERY commit, if `.pre-commit-config.yaml` exists, run `pre-commit run` on the staged files. Strict validation applies from the `spec(...)` commit onward: run `openspec validate <id> --strict` and fix all issues before the `spec(...)` and `tasks(...)` commits (and any later revision). Scaffold and early proposal commits skip it (it fails until a delta with `#### Scenario:` exists).
- Proposal revised after discussion: `proposal(<id>): update based on feedback`
- Specs written: `spec(<id>): define requirements`
- Tasks written: `tasks(<id>): define implementation steps`
Stage only `openspec/changes/<id>/`. Append the session's Co-Authored-By trailer to each message. Author comes from `git config user.name`; never hardcode.

## 5. Hand off
Summarize the change, list capabilities touched, and ask with AskUserQuestion whether to proceed to `/spec-apply <id>`, revise, or stop.
