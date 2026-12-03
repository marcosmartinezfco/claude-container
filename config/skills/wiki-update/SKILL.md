---
name: wiki-update
description: Revises existing pages in the personal wiki at ~/wiki when knowledge changed. Use when the user says update, fix, correct, or revise wiki pages, when new information updates or contradicts what a page says, after a fix, gotcha, decision, or schema change was learned in a session, or when working through a lint report's recommendations.
argument-hint: "[page names | description of new information | lint report path]"
allowed-tools: Read, Edit, Write, Grep, Glob, AskUserQuestion, ToolSearch, Bash(git -C ~/wiki status *), Bash(git -C ~/wiki diff *), Bash(git -C ~/wiki log *), Bash(git -C ~/wiki add *), Bash(git -C ~/wiki commit *), mcp__obsidian-wiki__obsidian_search_notes, mcp__obsidian-wiki__obsidian_get_note, mcp__obsidian-wiki__obsidian_list_notes, mcp__obsidian-wiki__obsidian_patch_note, mcp__obsidian-wiki__obsidian_replace_in_note, mcp__obsidian-wiki__obsidian_manage_frontmatter, Bash(python3 ~/wiki/scripts/wiki_check.py), Bash(git -C ~/geek/claude-container add config/skills/*), Bash(git -C ~/geek/claude-container commit *), Bash(git -C ~/geek/claude-container push)
---

# Wiki Update

Input: $ARGUMENTS

Show the change, get approval, edit in place, log, commit. Wiki root `~/wiki`; rules in `~/wiki/schema.md`. Prefer `obsidian-wiki` MCP tools (ToolSearch to load), else edit files directly.

## 1. Identify pages

- Named pages: resolve to a file (`architecture/`, `components/`, `decisions/`, `runbooks/`, `reference/`, `housing/`; no `pages/` dir).
- New information: read `index.md`, search the wiki for the affected entities, read those pages in full.
- Lint report (`maintenance/lint-*.md`): work through its recommendations item by item.
- If the target is ambiguous, ask with AskUserQuestion, listing candidate pages as options.

## 2. Propose, one page at a time

For each page show:

> **Current:** `<quoted existing text>`
> **Proposed:** `<replacement>`
> **Reason:** `<why>`
> **Source:** `<URL, file path, session, or command output>`

Always include Source; an unsourced edit is untraceable. Then ask with AskUserQuestion: options "Apply", "Apply with changes", "Skip this page". Never batch-apply; each page is confirmed separately.

## 3. Apply

- Edit in place; preserve everything not being changed.
- Bump `updated: <today>` in frontmatter.
- NEVER append dated "update" sections to page bodies. If existing pages have them (`## [Month] update`, `**Update:**`), offer to integrate them in place.
- Keep exact commands, errors, and versions.

## 4. Downstream effects

Grep `~/wiki` for `[[slug]]` of each updated page. For every linking page whose assertions may change, flag "[[other-page]] may also need updating" and offer the same propose/confirm flow. If the new info contradicts a claim, search all pages for that claim and update every occurrence.

## 5. Links, index, overview

- Keep `[[backlinks]]` bidirectional: any new link A -> B needs B -> A in context.
- `index.md`: update the line only if a page's summary changed; add a line if you created a page.
- `overview.md`: propose edits (same confirm flow) if the update changes Current Understanding, resolves an Open Question, or changes a key claim.

## 6. Log (no permission needed)

Insert at the top of `log.md`, directly under `# Wiki Log`, newest first:

```
## YYYY-MM-DD update | <area>: <one-line summary of what changed>
Reason: <why>
Source: <URL or description>
Pages updated: <paths>
```

Never edit past log entries.

Then bump `updated:` in `log.md` frontmatter to today.

## 7. Commit and push

Write `~/wiki` literally (with the tilde) so allowed-tools patterns match. Run `git -C ~/wiki status` first and stage only the files this run changed (`git -C ~/wiki add <paths>`). If unrelated modifications exist (for example `.obsidian/graph.json`), ask with AskUserQuestion whether to leave them out; never a blind `git add -A`. Append the session's Co-Authored-By trailer to the commit message if the harness specifies one.

Then: `git -C ~/wiki commit -m "docs: <what changed>"` and `git -C ~/wiki push`. The push is not pre-approved for this skill, so it will trigger a permission prompt; that is intended.

Also do this for log-only writes. On push failure report the exact error; never force-push. If the commit contains no changes (all skipped), say so and do not log.

The commit runs `wiki_check.py` via the pre-commit hook. If it fails, fix the reported errors and commit again (run `python3 ~/wiki/scripts/wiki_check.py` to recheck); never use `--no-verify`.

## Common mistakes

- Editing without a Source line.
- Skipping the downstream grep, leaving pages silently inconsistent.
- Skipping the log entry or the `updated:` bump.
- Batch-writing without per-page confirmation.
- Editing raw captures in `raw/`; they are source material, not living pages (only fix frontmatter).

## Improve this skill (last step, every run)

Skills here are self-reinforcing. Before your final report, ask: did any instruction in this skill mislead you, miss a case you hit, or need a workaround (including a false positive or gap in `~/wiki/scripts/wiki_check.py`)?

- If yes: make ONE small, targeted fix in `~/.claude/skills/wiki-update/` (SKILL.md or references/). Rewrite the instruction in place; do not append a lessons log, keep the skill as short or shorter. A check-script fix goes in the wiki repo with a matching `schema.md` change, committed with the wiki.
- Commit only that file: `git -C ~/geek/claude-container add config/skills/wiki-update/<file>`, `git -C ~/geek/claude-container commit -m "docs(skills): wiki-update: <what and why>"`, `git -C ~/geek/claude-container push`. Never stage other files there (other sessions may have uncommitted work).
- If nothing surfaced, change nothing. Mention in the final report what you improved, or "skill unchanged".
