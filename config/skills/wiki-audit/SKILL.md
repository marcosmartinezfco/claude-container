---
name: wiki-audit
description: Fact-checks a single page of the personal wiki at ~/wiki against its cited sources and writes an audit report to maintenance/. Use when the user asks to audit, verify, or fact-check a wiki page, after ingesting a high-stakes page, or when confidence in one page's accuracy is needed. Checks that every footnote supports its claim and finds uncited factual claims.
argument-hint: "<page name or path>"
disable-model-invocation: true
allowed-tools: Read, Write, Edit, Grep, Glob, Agent, AskUserQuestion, ToolSearch, WebFetch, Bash(git -C ~/wiki status *), Bash(git -C ~/wiki diff *), Bash(git -C ~/wiki log *), Bash(git -C ~/wiki add *), Bash(git -C ~/wiki commit *), Bash(git -C ~/wiki push), mcp__obsidian-wiki__obsidian_get_note, mcp__obsidian-wiki__obsidian_search_notes, mcp__obsidian-wiki__obsidian_write_note, Bash(python3 ~/wiki/scripts/wiki_check.py), Bash(git -C ~/geek/claude-container add config/skills/*), Bash(git -C ~/geek/claude-container commit *), Bash(git -C ~/geek/claude-container push)
---

# Wiki Audit

Target page: $ARGUMENTS

One page per run. Phase A finds uncited claims; Phase B verifies cited claims with one subagent per source file, in parallel. Wiki root `~/wiki`. Convention verified: `references/citations.md` (footnotes; not yet in `schema.md`, see step 8). Report format: `references/report-template.md`.

Writing the report under `~/wiki/maintenance/` is this wiki's convention and needs no permission.

## 1. Resolve the page

If no page was given, ask with AskUserQuestion (options: recently updated pages that have footnotes, found via `grep -l '^\[\^' -r ~/wiki`). Accept slug, filename, or path; find it in the typed directories (`architecture/`, `components/`, `decisions/`, `runbooks/`, `reference/`, `housing/`, `raw/`). Read it in full, noting frontmatter, every footnote definition `[^N]: ...`, and every `[^N]` reference.

Zero footnotes but factual content: every claim is a Phase A finding; skip Phase B. Zero footnotes because the page is first-hand operational knowledge (runbook, component): say the audit does not apply and stop.

## 2. Phase A, uncited claims (one subagent)

Dispatch one subagent with: full page text, `references/citations.md`, and the frontmatter `sources:` (if any). Task: list non-common-knowledge factual claims lacking a footnote as `(line, claim, suggested source or "unknown")`. Granularity is paragraph/claim, not sentence.

## 3. Phase B, cited claims (subagents in parallel)

Parse each footnote into target, locator, and quote or `[synthesis]` text. Resolve targets:

- `[[slug]]`: read that page; use its `**Raw source:**` or `**Source:**` line to reach the raw file in `raw/`.
- `raw/<file>`: read it directly.
- URL: scan `~/wiki/raw/*.md` frontmatter for a `source:` equal to the URL (web-clipper field; filenames do not match URLs). A matching capture is the cached copy; otherwise verdict `source-missing`. Do not re-fetch during the audit; re-fetching belongs to the fix step, with user approval.

Group footnotes by resolved file and dispatch one subagent per file, all in one message so they run in parallel. Give each: the source content, its footnotes (number, locator, quote or synthesis text), and the rubric:

- supported: quote appears at the locator, or the `[synthesis]` text honestly summarizes the range
- unsupported: quote absent at the locator, or the source contradicts the claim
- partial: paraphrase presented as a quote without `[synthesis]`, or the description overstates the range

Unsupported and partial verdicts must include what the source actually says. Subagents cannot ask the user questions; keep every question in this parent thread.

## 4. Report

Write `~/wiki/maintenance/audit-<page-slug>-YYYY-MM-DD.md` per `references/report-template.md`. Add it to the `## Maintenance` section of `index.md`, creating the section if missing, appending without reordering (`- [[audit-<page-slug>-YYYY-MM-DD]] — Audit of [[<page-slug>]]`).

## 5. Offer fixes, one category at a time

For each non-empty category ask with AskUserQuestion: "Apply fixes for <category>?" Options "Show diffs and apply", "Skip". Categories: uncited (propose footnotes from the sources, or weaken/remove claims), unsupported (correct to what the source says), partial (tighten wording or add `[synthesis]`), source-missing (re-fetch the URL to `raw/`, or drop the citation). Show the exact diff before each write. Fix in place and bump `updated:`.

## 6. Log

Insert at the top of `log.md`, under `# Wiki Log`:

```
## YYYY-MM-DD audit | [[<page-slug>]] — N supported, N unsupported, N partial, N uncited
Report: [[audit-<page-slug>-YYYY-MM-DD]]
Fixed: <list, or "none yet — fixes offered">
```

Then bump `updated:` in `log.md` frontmatter to today.

## 7. Commit and push

Write `~/wiki` literally (with the tilde) so allowed-tools patterns match. Run `git -C ~/wiki status` first and stage only the files this run changed (`git -C ~/wiki add <paths>`). If unrelated modifications exist (for example `.obsidian/graph.json`), ask with AskUserQuestion whether to leave them out; never a blind `git add -A`. Append the session's Co-Authored-By trailer to the commit message if the harness specifies one.

Then: `git -C ~/wiki commit -m "docs: audit <page-slug> YYYY-MM-DD"` and `git -C ~/wiki push`.

On push failure report the exact error; never force-push.

The commit runs `wiki_check.py` via the pre-commit hook. If it fails, fix the reported errors and commit again (run `python3 ~/wiki/scripts/wiki_check.py` to recheck); never use `--no-verify`.

## 8. Report to user

Report path, a one-line verdict (for example "5/8 cited claims verified, 2 uncited found"), and whether fixes were applied. If `schema.md` has no citation convention, ask with AskUserQuestion whether to add a Citations section (content from `references/citations.md`) to `schema.md`, then follow the log and commit steps for that change too.

## Improve this skill (last step, every run)

Skills here are self-reinforcing. Before your final report, ask: did any instruction in this skill mislead you, miss a case you hit, or need a workaround (including a false positive or gap in `~/wiki/scripts/wiki_check.py`)?

- If yes: make ONE small, targeted fix in `~/.claude/skills/wiki-audit/` (SKILL.md or references/). Rewrite the instruction in place; do not append a lessons log, keep the skill as short or shorter. A check-script fix goes in the wiki repo with a matching `schema.md` change, committed with the wiki.
- Commit only that file: `git -C ~/geek/claude-container add config/skills/wiki-audit/<file>`, `git -C ~/geek/claude-container commit -m "docs(skills): wiki-audit: <what and why>"`, `git -C ~/geek/claude-container push`. Never stage other files there (other sessions may have uncommitted work).
- If nothing surfaced, change nothing. Mention in the final report what you improved, or "skill unchanged".
