---
name: new-oss-project
description: "Bootstraps a new public GitHub project in any language (stack-specific details live in per-language profiles): scaffold, OpenSpec, PR-only workflow with CI gate, branch protection, anti-AI-slop lint config, CONTRIBUTING with Gen-AI disclosure, pre-commit, token-savior registration. Use when the user wants to start, open or scaffold a new open-source repo, or says \"set it up like iptv\"."
---

# New open-source project

This file is language-agnostic. Everything that depends on the language (scaffold command, toolchain check, lint/format/test tools, CI and pre-commit templates, placeholder values, reference repo, gotchas) lives in the matching profile in `references/stack-profiles.md`; read it as soon as the stack is chosen. Past runs are listed per profile; the wiki runbook is `runbooks/new-oss-project.md`.
Follow the order below. Ask missing inputs with AskUserQuestion (never inline questions). Reusable artifacts live in `templates/` (copy, substitute placeholders, then adapt) and per-language details in `references/stack-profiles.md`.

## Template placeholders

Substitute every `{{...}}` before committing; `grep -rn '{{' --exclude-dir=.git .` must come back empty (ignore hits in unrelated `openspec/` prose).

| Placeholder | Meaning |
|-------------|---------|
| `{{repo}}` | GitHub repo / package name |
| `{{gh_user}}` | GitHub user for CODEOWNERS (`gh api user --jq .login`) |
| `{{test_hint}}`, `{{local_check_cmd}}` | PR template: how tests run, command the checklist refers to |
| `{{ci_steps}}`, `{{setup_commands}}`, `{{tools}}`, `{{config_files}}`, `{{style_rules}}`, `{{local_caveats}}` | CONTRIBUTING sections |

Values per stack are listed in `references/stack-profiles.md`. In `CONTRIBUTING.md`, `{{setup_commands}}` already sits inside a ```` ```bash ```` fence (substitute bare commands, one per line, no extra fence) and `{{style_rules}}` follows a `- ` bullet (substitute one sentence, no leading dash).

## 0. Gather inputs (AskUserQuestion)

- Project name / GitHub repo name, one-line description, target dir (default `~/geek/<name>`)
- **Main language and framework** (always ask; options: Python, Swift, TypeScript/Node, Go, Rust, other; then a follow-up for framework/project type, e.g. Python: library / CLI / FastAPI service / data pipeline). This decides scaffold, lint/format/test tools and CI (steps 1 and 4). Use the matching profile in `references/stack-profiles.md`; for a stack with no profile, propose the ecosystem's standard tools and confirm before writing.
- Visibility (default public) and license (always ask; MIT/Apache-2.0 are typical)
- If the stack is undecided, give recommendations with tradeoffs first (e.g. native vs cross-platform; start single-platform, migrate later). When the user cites an existing app as a style reference, look up what it is built with and say so; that usually settles the stack.
- If the product depends on a third-party device, API or data source, web-search its current access route (official API, deprecations, unofficial protocols) before fixing scope, and offer the unverified parts as a later spike rather than v1 (e.g. an official cloud API in v1, an undocumented device protocol deferred). Also spell out, before scaffolding, what the user and each end user must set up to get access (developer accounts, cloud projects, OAuth clients, app review) and confirm it's acceptable; one project was deleted right after bootstrap because a per-user Google Cloud OAuth setup surfaced too late.

AskUserQuestion takes at most 4 questions per call: batch them (identity + stack + license first, follow-ups second). Check `gh auth status` first, and the toolchain listed in the chosen profile once the stack is known.

## 1. Scaffold + repo

1. `mkdir -p <dir> && cd <dir> && git init -b main`
2. Scaffold with the stack's native tool (see the stack profile). Add `.gitignore` incl. `.token-savior-cache.json`, `.DS_Store`, build dirs.
3. Minimal README, plus `LICENSE` for the chosen license (MIT: `curl -s https://raw.githubusercontent.com/spdx/license-list-data/main/text/MIT.txt`, fill `<year>` and `<copyright holders>` from `git config user.name`). Make sure the scaffold builds and passes the stack's lint rules (see profile gotchas), then first commit `chore: scaffold <name>`.
4. Confirm with AskUserQuestion (name, visibility, owner) before creating: this publishes a repo. Then `gh repo create <name> --public --source=. --remote=origin --description "<desc>" --push`

## 2. OpenSpec

- `openspec init . --tools claude` (never hand-mkdir under `openspec/`)
- First change: `openspec new change add-repo-contribution-workflow --description "PR-only workflow with CI gate, branch protection, contribution guidelines to keep AI-assisted contributions high quality"`
- `openspec init` also writes `.claude/` (opsx commands/skills); commit it.
- Fast path: copy `proposal.md`, `design.md`, `tasks.md` and `specs/` from the archived `add-repo-contribution-workflow` change of the profile's reference repo (`<ref>/openspec/changes/archive/*-add-repo-contribution-workflow/`), then remove project-specific text (grep for the old repo's name and features), swap tool names for the chosen stack's, reset every `[x]` to `[ ]` and strip the per-task completion notes. If the stack has no reference repo yet, write the change from scratch with the same structure (capabilities `contribution-workflow` and `code-quality-tooling`). Keep the proposal's `## Why` under 1000 characters (`validate --strict` passes, but `archive` warns).
- Write proposal/design/specs/tasks; `openspec validate <id> --strict`; commit per the global OpenSpec commit convention (`proposal(...)`, `spec(...)`, `tasks(...)`, `feat(...)`, `archive(...)`). Include local pre-commit hooks in this change's scope, not as follow-up.
- Then plan the product itself as further OpenSpec changes.

## 3. Register with token-savior

Token-savior (verified against 4.21.0 source, see wiki `reference/token-savior.md`) builds its project list once, when the stdio server starts (one server per Claude session): from `WORKSPACE_ROOTS` if set, otherwise by auto-discovery of (1) the project containing the session's cwd (nearest ancestor with `.git`/`pyproject.toml`/`package.json`/`Cargo.toml`/`go.mod`...) and (2) direct children of `~/projects ~/dev ~/src ~/code ~/repos ~/work ~/git ~/workspace ~/Projects ~/Developer`. `~/geek` is not in that list, and `~/package.json` exists, so a session started from `~/geek` lists only `marcos` (`~`).

After creating the repo:
1. `set_project_root` on the new dir (registers, indexes and activates it for this session), then `reindex` if needed. This also appends the path to `~/.local/share/token-savior/registered_projects.json`.
2. That persisted file is NOT loaded into `list_projects` at startup. In a later session the repo is reachable with `switch_project('<name>')` (or `switch_project('<absolute path>')`), but it will not be listed until then.
3. Simplest routine: start sessions with `cd ~/geek/<repo> && claude`, so auto-discovery registers that repo.
4. To have several projects listed in every session, set `WORKSPACE_ROOTS=/abs/a,/abs/b` (comma-separated project paths, not parents, no globs) in the token-savior MCP server's env. This is a user config change (`claude mcp` settings); do not edit `~/.claude.json` yourself, give the user the command. It disables auto-discovery, so every new project must be appended.

Keep `.token-savior-cache.json` gitignored (it is a per-project index cache and registers nothing).

## 4. Quality tooling (the "anti-slop" layer)

Implement via the OpenSpec change above, on a feature branch (the only commit allowed on `main` directly is the scaffold). Lint config: errors (not warnings) for the language's unsafe escape hatches (the profile lists them, e.g. force unwraps, bare excepts, `any`, `unwrap()`); size/complexity limits as warnings (tune from real friction). Then copy from `templates/` (the profile names the stack-specific files):

| Template | Destination | Notes |
|----------|-------------|-------|
| `ci-<stack>.yml` | `.github/workflows/ci.yml` | on `pull_request` to `main`; the single job must be named `build-and-check` (branch protection references it); test step skips gracefully if no tests exist. Free runners for public repos |
| `pre-commit-<stack>.yaml` | `.pre-commit-config.yaml` | local hooks mirroring CI. Then install pre-commit (as the profile says) and `pre-commit install`, and verify the hook blocks a deliberate violation |
| `CONTRIBUTING.md` | `CONTRIBUTING.md` | PR-only workflow, setup, style, PR guidelines, **Gen-AI disclosure policy** (adapted from Apache Airflow's contributing docs; keep the credit) |
| `pull_request_template.md` | `.github/pull_request_template.md` | what/why, how tested, Gen-AI disclosure checkboxes, checklist |
| `CODEOWNERS` | `.github/CODEOWNERS` | `* @{{gh_user}}` |
| `branch-protection.json` | used in step 5, not committed | |

Plus any stack-only config the profile lists (copied from its reference repo or merged from a fragment in `templates/`). For a stack without a profile there are no templates: write `ci.yml` and `.pre-commit-config.yaml` by analogy with an existing one, keep the job name `build-and-check`, and add a profile and templates at the end (see "Keep this skill current").

## 5. Land it, then lock `main`

1. Branch, commit (conventional commits + attribution line), push, `gh pr create` (PR body follows the template, with Gen-AI disclosure).
2. Poll `gh pr checks <n>` until CI is green; if it fails read `gh run view <id> --log-failed`, fix, repeat.
3. `gh pr merge <n> --squash --delete-branch`; this PR is deliberately the last one merged before protection.
4. Confirm with AskUserQuestion, then enable branch protection (it changes repo settings; the job name must have run at least once to be selectable):

```bash
gh api repos/<user>/<repo>/branches/main/protection --method PUT \
  -H "Accept: application/vnd.github+json" --input <base>/templates/branch-protection.json
```

   `<base>` is the skill's base directory announced when the skill loads. Use `--input` with a JSON file; nested `-f` flags for `checks[]` are fragile. Verify with a GET. Optionally `gh repo edit --delete-branch-on-merge`.

## 6. Archive + wiki

`spec-archive` and `wiki-ingest` are user-invoked only, so this skill cannot call them. Ask the user (AskUserQuestion) whether to run `/spec-archive <id>` and `/wiki-ingest` themselves, or to do both inline as below. Either way, never `--yes` / `--skip-specs`.

**Archive inline** (the Bash tool has no TTY, so a bare `openspec archive <id>` dies with "User force closed the prompt"):
1. `openspec validate <id> --strict` must be clean; fix warnings first, and update the spec deltas if what was built differs from them.
2. Dry run `openspec archive <id> </dev/null`; it aborts at the first prompt and changes nothing. Relay the prompt text to the user with AskUserQuestion.
3. On approval only, answer it: `printf 'y\n' | openspec archive <id>`. Prompts are read one at a time, so if another appears the run aborts again with nothing applied: relay it, get approval, then supply one delayed `y` per approved prompt, e.g. `(printf 'y\n'; sleep 1; printf 'y\n') | openspec archive <id>`. This answers the prompts after explicit approval; it is not `--yes`.
4. Review `git diff openspec/specs/` (ADDED/MODIFIED/REMOVED match what was built) and that `openspec/changes/archive/YYYY-MM-DD-<id>/` exists; commit `archive(<id>): completed` (pre-commit first, attribution trailer).
5. Confirm specs reach `main`: `git fetch origin && git diff origin/main -- openspec/specs`. A non-empty diff means the archive commit is stranded off `main` and must go through a PR (ask before pushing or opening one). Once protection is on, this is always the case: archive on an `archive/<id>` branch and update any paths that still point at `openspec/changes/<id>/` (e.g. comments in lint config) to the archived location.

**Wiki inline** (the wiki is `~/wiki`, a shared repo; write `~/wiki` literally with the tilde):
1. Create `components/<name>.md` with frontmatter `tags: [component, <topic>]` and `updated: <today>`; write for a reader with no context (exact commands, versions), and cite or drop non-obvious claims. Link related pages and add a link back from them.
2. `index.md`: add `- [[<name>]] — <summary> _(ingested YYYY-MM-DD)_` under the right section and bump `updated:`.
3. `log.md`: insert at the top, after the `Append-only changelog...` line under `# Wiki Log` (newest first, never edit past entries). That line itself contains `` `## YYYY-MM-DD — summary` ``, so never locate the insertion point by searching for the first `## `; anchor on the full line instead:
   ```
   ## YYYY-MM-DD — <area>: <one-line summary>
   Pages written: components/<name>.md
   Source: <repo URL>
   ```
   then bump `updated:` in the `log.md` frontmatter.
4. `git -C ~/wiki status`; stage only the files you changed (`git add <paths>`, never a blind `git add -A`; ask about unrelated modifications such as `.obsidian/graph.json`), commit `docs: add <name> component page` with the session's Co-Authored-By trailer, and `git -C ~/wiki push`. On push failure report the exact error and never force-push.

## Gotchas (all stacks)

- Solo repo: don't set `require_code_owner_reviews`; authors can't review their own PRs, so it can never be satisfied. Approval count 0 is intended; CI + PR-only is the gate.
- Pin the language/tools version to what the CI runner has, not what the local toolchain wrote; a newer local toolchain silently raises the minimum and fails the first CI run.
- AskUserQuestion takes at most 4 questions per call.
- Archive commits can be stranded off `main` if the PR merges only the code commits; check specs landed.
- Don't leave stray `.md`/`.json` files in the repo root (global File Hygiene rule).

## Keep this skill current

Every run teaches something. Before finishing, ask the user whether to fold the learnings back in, then: put language-specific findings in that stack's profile (its gotchas, placeholder values, reference repo, past runs), and only generic ones here. A stack used for the first time gets a new profile and its `ci-<stack>.yml` / `pre-commit-<stack>.yaml` templates. Mirror notable gotchas in the wiki runbook `runbooks/new-oss-project.md`. Then commit and push `~/.claude/skills` (its own git repo; stage only `new-oss-project/`).
