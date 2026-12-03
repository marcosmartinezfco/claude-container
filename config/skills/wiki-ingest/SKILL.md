---
name: wiki-ingest
description: Ingests new material into the personal wiki at ~/wiki. Use when the user asks to add, file, process, or ingest a source (URL, article, paper, file, transcript, error log, session learnings, or the inbox/ drop zone) into the wiki. One ingest may touch 10-15 pages.
argument-hint: "[file path | URL | 'inbox' | pasted text]"
disable-model-invocation: true
allowed-tools: Read, Write, Edit, Grep, Glob, WebFetch, AskUserQuestion, ToolSearch, Bash(git -C ~/wiki status *), Bash(git -C ~/wiki diff *), Bash(git -C ~/wiki log *), Bash(git -C ~/wiki add *), Bash(git -C ~/wiki commit *), Bash(git -C ~/wiki push), Bash(cp * ~/wiki/raw/*), Bash(git -C ~/wiki rm *), mcp__obsidian-wiki__obsidian_search_notes, mcp__obsidian-wiki__obsidian_get_note, mcp__obsidian-wiki__obsidian_list_notes, mcp__obsidian-wiki__obsidian_write_note, mcp__obsidian-wiki__obsidian_patch_note, mcp__obsidian-wiki__obsidian_append_to_note, mcp__obsidian-wiki__obsidian_delete_note, Bash(python3 ~/wiki/scripts/wiki_check.py), Bash(git -C ~/geek/claude-container add config/skills/*), Bash(git -C ~/geek/claude-container commit *), Bash(git -C ~/geek/claude-container push)
---

# Wiki Ingest

Source: $ARGUMENTS

Wiki root `~/wiki`. Prefer `obsidian-wiki` MCP tools (ToolSearch to load; needs Obsidian running), else edit files directly. Read `~/wiki/schema.md` first: it is the source of truth. Templates: `references/page-templates.md`. Citation convention: `references/citations.md`.

## 1. Accept and read the source

- File path: read it; copy to `~/wiki/raw/<filename>` if not already there.
- `inbox`: list `~/wiki/inbox/` (ignore `README.md`) and treat each file as a source.
- URL: fetch with WebFetch; save the content to `~/wiki/raw/<slug>.md`.
- Pasted text or session learnings: use as given; no raw copy needed unless the user wants one.

Read it fully (in sections if long). Never write from a partial read.

## 2. Check the wiki first

Read `index.md`, then search for pages on the same entities (grep/MCP search). Note which pages are affected and any contradictions with the source.

## 3. Surface takeaways BEFORE writing

Tell the user 3-5 takeaways, which pages will be created or updated, and any contradictions. Then ask with AskUserQuestion: "Anything to emphasize?" Options: "Proceed as summarized", "Emphasize specific points", "Skip contradicting claims", "Change scope". Wait for the answer.

## 4. Decide where knowledge lives

Follow schema Ingest rule: update affected pages (preserve content, refine in place), create new pages only for genuinely new topics. Pick the typed directory: `architecture/`, `components/` (one page per service), `decisions/`, `runbooks/`, `reference/`, `housing/`. Slugs: lowercase, hyphens. Raw captures stay in `raw/`; a source page is optional and only worth it for a long or high-stakes source, in which case it lives in `reference/`.

## 5. Write

- Frontmatter on every page: `tags: [<type>, <topic>]`, `updated: <today>`; optional `sources: [...]`.
- Write for a reader with no conversation context: exact commands, error messages, versions.
- Cite non-obvious factual claims per `references/citations.md`; if you cannot cite, weaken or drop the claim.
- Edit existing pages IN PLACE. Never append dated "update" sections; the log is the journal.
- Self-check once: re-read the draft for uncited claims and placeholder text.

## 6. Backlinks (do not skip)

For each page written or updated, add `[[links]]` to related pages AND add a link back from those pages in context (bidirectional, per schema). Grep the wiki for other pages that mention the new entities without linking.

## 7. Index, overview, log

- `index.md`: add a line under the right section for every NEW page: `- [[slug]] — <summary> _(ingested YYYY-MM-DD)_`; update the summary if a page's scope changed. Bump `updated:`.
- `overview.md`: update Key Entities, Current Understanding, or Open Questions only if the ingest shifts them.
- `log.md`: insert at the top, directly under `# Wiki Log`:
  ```
  ## YYYY-MM-DD ingest | <area>: <one-line summary>
  Pages written: <paths>
  Pages updated: <paths>
  Source: <URL, path, or description>
  ```
  Newest first. Never edit past entries.

Then bump `updated:` in `log.md` frontmatter to today.

## 8. Commit and push

Write `~/wiki` literally (with the tilde) so allowed-tools patterns match. Run `git -C ~/wiki status` first and stage only the files this run changed (`git -C ~/wiki add <paths>`). If unrelated modifications exist (for example `.obsidian/graph.json`), ask with AskUserQuestion whether to leave them out; never a blind `git add -A`. Append the session's Co-Authored-By trailer to the commit message if the harness specifies one.

Then: `git -C ~/wiki commit -m "docs: ingest <topic>"` and `git -C ~/wiki push`.

Push failure: report the exact error; never force-push. Never commit secrets (redact tokens and keys before writing them into pages).

The commit runs `wiki_check.py` via the pre-commit hook. If it fails, fix the reported errors and commit again (run `python3 ~/wiki/scripts/wiki_check.py` to recheck); never use `--no-verify`.

## 9. Clear the inbox item

Only if the source came from `~/wiki/inbox/` and a copy exists in `raw/`: ask with AskUserQuestion, as a separate step from earlier questions, "Delete the inbox original?" Options: "Yes, delete", "Keep it". (`inbox/README.md` documents delete-when-done; the explicit yes here is deliberately stricter.) Delete only on an explicit yes, then delete with `git -C ~/wiki rm <file>` if the file is tracked, otherwise the MCP delete tool (`git rm` fails on untracked files) and commit the deletion (same or clearly labelled follow-up commit).

## 10. Report

List pages created, pages updated, pages that received backlinks, and index/overview/log changes.

## Common mistakes

- Appending `## <date> update` sections instead of editing in place.
- Skipping backlinks or the index entry for a new page.
- Summarizing an abstract rather than synthesizing.
- Inventing `wiki/pages/`, `title:`/`sources:` requirements, or `[date] op` log headings: this wiki uses typed directories, `tags`+`updated` frontmatter, and `## YYYY-MM-DD <op> | <summary>` (see schema.md).
- Forgetting to commit and push: the wiki is a shared repo.

## Improve this skill (last step, every run)

Skills here are self-reinforcing. Before your final report, ask: did any instruction in this skill mislead you, miss a case you hit, or need a workaround (including a false positive or gap in `~/wiki/scripts/wiki_check.py`)?

- If yes: make ONE small, targeted fix in `~/.claude/skills/wiki-ingest/` (SKILL.md or references/). Rewrite the instruction in place; do not append a lessons log, keep the skill as short or shorter. A check-script fix goes in the wiki repo with a matching `schema.md` change, committed with the wiki.
- Commit only that file: `git -C ~/geek/claude-container add config/skills/wiki-ingest/<file>`, `git -C ~/geek/claude-container commit -m "docs(skills): wiki-ingest: <what and why>"`, `git -C ~/geek/claude-container push`. Never stage other files there (other sessions may have uncommitted work).
- If nothing surfaced, change nothing. Mention in the final report what you improved, or "skill unchanged".
