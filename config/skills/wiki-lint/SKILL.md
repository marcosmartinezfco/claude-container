---
name: wiki-lint
description: Health-checks the personal wiki at ~/wiki and writes a lint report to maintenance/. Use when the user asks to lint the wiki, health-check it, or find broken links, orphan pages, contradictions, stale pages, missing frontmatter, missing concept pages, or coverage gaps across many pages (single-page fact-checking is wiki-audit). Suggested after every 5-10 ingests.
disable-model-invocation: true
allowed-tools: Read, Write, Edit, Grep, Glob, AskUserQuestion, ToolSearch, Bash(git -C ~/wiki status *), Bash(git -C ~/wiki diff *), Bash(git -C ~/wiki log *), Bash(git -C ~/wiki add *), Bash(git -C ~/wiki commit *), Bash(git -C ~/wiki push), Bash(date *), mcp__obsidian-wiki__obsidian_list_notes, mcp__obsidian-wiki__obsidian_get_note, mcp__obsidian-wiki__obsidian_search_notes, mcp__obsidian-wiki__obsidian_write_note, Bash(python3 ~/wiki/scripts/wiki_check.py), Bash(git -C ~/geek/claude-container add config/skills/*), Bash(git -C ~/geek/claude-container commit *), Bash(git -C ~/geek/claude-container push)
---

# Wiki Lint

Audit `~/wiki`, write a report, offer fixes, log, commit. Rules come from `~/wiki/schema.md` (Lint section) and past rulings in `maintenance/lint-*.md`. Exact checks: `references/checklist.md`. Report format: `references/report-template.md`.

Writing a report file under `~/wiki/maintenance/` is this wiki's own convention (documented in schema.md) and is allowed without asking; do not write reports anywhere else.

## 1. Inventory

1. Read `schema.md`, `index.md`, `overview.md`, and the most recent `maintenance/lint-*.md` (carry over unresolved items and rulings).
2. List all `.md` files under `~/wiki` (exclude `.git/`, `.obsidian/`, `.claude/`, `maintenance/`). Build: slug set (file name without `.md`), all `[[links]]`, frontmatter of each page, inbound-link counts.
3. Non-`.md` files (`.xlsx`, `.txt`, `.bak`) are valid link targets; do not treat them as pages.

## 2. Run the checks

First run `python3 ~/wiki/scripts/wiki_check.py`: it covers the mechanical rules (frontmatter, log headers, index completeness, broken links, clutter, in-flight status); take its errors and warnings as given. Then follow `references/checklist.md` for the judgment checks the script cannot do (contradictions, stale claims, missing concept pages, coverage gaps). Severity:

- Errors: broken links, missing `tags:` or `updated:` frontmatter (the schema's required set; do NOT demand `title` or `sources`).
- Warnings: orphans, contradictions, stale claims (older than 90 days AND time-sensitive wording or version numbers), dated update sections in page bodies, missing `index.md` entries, index entries pointing nowhere.
- Info: missing concept pages (3+ references), coverage gaps from `overview.md` Open Questions, missing cross-references, non-bidirectional links.

Apply prior rulings: template placeholders inside `schema.md` and past reports are excluded; non-`.md` link targets that resolve to real files are fine; clipper author `[[Name]]` links in `raw/` are false broken links (fix is unlinking); a deliberately parked or archived cohort with a "frozen as of" qualifier is exempt from stale flags.

## 3. Write the report

Write `~/wiki/maintenance/lint-YYYY-MM-DD.md` (today's date; if it exists, overwrite only after checking it is today's). Add `- [[lint-YYYY-MM-DD]] — Lint report YYYY-MM-DD` to the `## Maintenance` section of `index.md`. Append the line (create the `## Maintenance` section if missing); do not reorder existing lines.

## 4. Offer fixes

Ask with AskUserQuestion (multiSelect) which fix categories to apply, e.g. "Remove or unlink broken links", "Add missing cross-references/backlinks", "Add missing frontmatter", "Integrate dated update sections in place", "None, report only". For each chosen category show the exact diff and confirm before writing. Never change page substance to resolve a contradiction without asking which side is right (AskUserQuestion with the two claims as options). Do not add `status: orphan` tags; fix orphans by linking.

## 5. Log

Insert at the top of `log.md`, under `# Wiki Log`:

```
## YYYY-MM-DD lint | N errors, N warnings, N info
Report: [[lint-YYYY-MM-DD]]
Fixed: <what was fixed, or "none yet — fixes offered">
```

Then bump `updated:` in `log.md` frontmatter to today.

## 6. Commit and push

Write `~/wiki` literally (with the tilde) so allowed-tools patterns match. Run `git -C ~/wiki status` first and stage only the files this run changed (`git -C ~/wiki add <paths>`). If unrelated modifications exist (for example `.obsidian/graph.json`), ask with AskUserQuestion whether to leave them out; never a blind `git add -A`. Append the session's Co-Authored-By trailer to the commit message if the harness specifies one.

Then: `git -C ~/wiki commit -m "docs: lint report YYYY-MM-DD — N errors, N warnings, N info"` and `git -C ~/wiki push`.

On push failure report the exact error; never force-push.

The commit runs `wiki_check.py` via the pre-commit hook. If it fails, fix the reported errors and commit again (run `python3 ~/wiki/scripts/wiki_check.py` to recheck); never use `--no-verify`.

## 7. Report to user

Counts by severity, the top items, what was fixed, path to the report.

## Improve this skill (last step, every run)

Skills here are self-reinforcing. Before your final report, ask: did any instruction in this skill mislead you, miss a case you hit, or need a workaround (including a false positive or gap in `~/wiki/scripts/wiki_check.py`)?

- If yes: make ONE small, targeted fix in `~/.claude/skills/wiki-lint/` (SKILL.md or references/). Rewrite the instruction in place; do not append a lessons log, keep the skill as short or shorter. A check-script fix goes in the wiki repo with a matching `schema.md` change, committed with the wiki.
- Commit only that file: `git -C ~/geek/claude-container add config/skills/wiki-lint/<file>`, `git -C ~/geek/claude-container commit -m "docs(skills): wiki-lint: <what and why>"`, `git -C ~/geek/claude-container push`. Never stage other files there (other sessions may have uncommitted work).
- If nothing surfaced, change nothing. Mention in the final report what you improved, or "skill unchanged".
