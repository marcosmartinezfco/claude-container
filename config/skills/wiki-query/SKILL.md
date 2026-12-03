---
name: wiki-query
description: Answers questions from the personal knowledge wiki at ~/wiki (Obsidian vault) with [[page]] citations instead of general knowledge. Use when the user asks how something in their setup works, what was decided and why, how to fix a known failure, what the wiki says about X, or before any non-trivial task where prior notes (architecture, components, runbooks, decisions, reference) may exist.
argument-hint: "[question]"
allowed-tools: Read, Grep, Glob, AskUserQuestion, ToolSearch, Bash(git -C ~/wiki status *), Bash(git -C ~/wiki diff *), Bash(git -C ~/wiki log *), Bash(git -C ~/wiki add *), Bash(git -C ~/wiki commit *), mcp__obsidian-wiki__obsidian_search_notes, mcp__obsidian-wiki__obsidian_get_note, mcp__obsidian-wiki__obsidian_list_notes, Bash(python3 ~/wiki/scripts/wiki_check.py), Edit, Bash(git -C ~/geek/claude-container add config/skills/*), Bash(git -C ~/geek/claude-container commit *), Bash(git -C ~/geek/claude-container push)
---

# Wiki Query

Question: $ARGUMENTS (if empty, use the question from the conversation).

Answer from the wiki, not from memory. The wiki may contradict what you believe; that contradiction is signal.

## 0. Access

Wiki root is `~/wiki` (git repo `marcosmartinezfco/wiki`). Prefer the `obsidian-wiki` MCP tools (load via ToolSearch if deferred; needs Obsidian running with Local REST API). If they fail, read files directly under `~/wiki`. Conventions are in `~/wiki/schema.md`; read it if you will write anything.

## 1. Find pages

1. Read `~/wiki/index.md` (sections: Architecture, Components, Decisions, Runbooks, Reference, Housing, Maintenance).
2. Search for keywords (MCP search or Grep across `~/wiki`, skipping `raw/` unless the question is about a source).
3. Read the relevant pages in full, then follow one level of `[[links]]` where they look relevant. Read `overview.md` for open questions when the question is broad.

## 2. Answer

- Ground every claim in a page you read; cite inline as `[[page-name]]` (file name without `.md`, no directory).
- Note agreement and disagreement between pages; say which is newer via frontmatter `updated:`.
- Flag gaps explicitly: "the wiki has no page on X", "[[page]] does not cover Y". If a page is older than ~90 days and the topic moves fast, say so.
- Shape: factual -> prose; comparison -> table; how-it-works or procedure -> numbered steps; broad topic -> summary plus open questions.
- If the wiki has nothing, say so, then answer from general knowledge clearly labelled as not from the wiki.

## 3. Offer to file it

Only when the answer synthesizes several pages or reveals a gap worth keeping, ask with AskUserQuestion: "File this answer?" Options: "Yes, new page", "Yes, add to an existing page", "No". Skip the question for trivial lookups.

If yes, follow `~/wiki/schema.md` (Query rule: gaps become stub pages):
- Pick the typed directory that fits (`reference/`, `architecture/`, `decisions/`, `runbooks/`, `components/`). There is no `pages/` directory.
- Frontmatter is `tags: [...]` and `updated: YYYY-MM-DD`. Use `[[backlinks]]` both ways: link to every cited page and add a link back from the pages it most relates to.
- Add a line to `index.md` under the matching section; add a `log.md` entry.
- Log format: `## YYYY-MM-DD query | <one-line summary>` inserted at the TOP of `log.md`, directly under `# Wiki Log`, newest first, never edit past entries; then bump `updated:` in `log.md` frontmatter to today.
- Commit and push, only if something was written. Write `~/wiki` literally (with the tilde) so allowed-tools patterns match. Run `git -C ~/wiki status` first and stage only the files this run changed (`git -C ~/wiki add <paths>`). If unrelated modifications exist (for example `.obsidian/graph.json`), ask with AskUserQuestion whether to leave them out; never a blind `git add -A`. Append the session's Co-Authored-By trailer to the commit message if the harness specifies one. Then `git -C ~/wiki commit -m "docs: <what changed>"` and `git -C ~/wiki push`. Write, Edit, and push are not pre-approved for this skill, so each will prompt; the AskUserQuestion above is the real gate. If push fails, report the exact error; never force-push or discard changes.

The commit runs `wiki_check.py` via the pre-commit hook. If it fails, fix the reported errors and commit again (run `python3 ~/wiki/scripts/wiki_check.py` to recheck); never use `--no-verify`.

If the user declines, write nothing: no log entry, no commit.

## Common mistakes

- Answering from memory without opening pages.
- Citing pages you only saw in search snippets.
- Writing to the wiki without asking (files, log, or commit).

## Improve this skill (last step, every run)

Skills here are self-reinforcing. Before your final report, ask: did any instruction in this skill mislead you, miss a case you hit, or need a workaround (including a false positive or gap in `~/wiki/scripts/wiki_check.py`)?

- If yes: make ONE small, targeted fix in `~/.claude/skills/wiki-query/` (SKILL.md or references/). Rewrite the instruction in place; do not append a lessons log, keep the skill as short or shorter. A check-script fix goes in the wiki repo with a matching `schema.md` change, committed with the wiki.
- Commit only that file: `git -C ~/geek/claude-container add config/skills/wiki-query/<file>`, `git -C ~/geek/claude-container commit -m "docs(skills): wiki-query: <what and why>"`, `git -C ~/geek/claude-container push`. Never stage other files there (other sessions may have uncommitted work).
- If nothing surfaced, change nothing. Mention in the final report what you improved, or "skill unchanged".
