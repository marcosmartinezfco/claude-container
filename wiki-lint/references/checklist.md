# Lint checklist

Derived from `~/wiki/schema.md` and rulings in `maintenance/lint-2026-07-18.md` and `lint-2026-08-04.md`. Verify each rule against the current schema before running; schema wins on conflict.

## Errors
1. Broken links: `[[target]]` (strip `|alias` and `#heading`) where no `<target>.md` exists anywhere in the vault and no file with that exact name (including extension) exists. Exclusions: template placeholders in `schema.md`, past lint reports, and this checklist; non-`.md` targets that resolve to real files; clipper author links in `raw/` (report as false positive, fix = unlink in `author:`).
2. Frontmatter: every page has `tags: [...]` and `updated: YYYY-MM-DD`. Raw clippings keep clipper fields but still need `updated:` (use their `created` date). `title:` and `sources:` are NOT required.

## Warnings
3. Orphans: zero inbound `[[links]]` from other pages (index.md and overview.md count as inbound only for pages they list; report pages that appear only in index as "index-only"). Raw captures with no synthesis page linking them are orphans; fix by adding a `**Raw source:** [[slug]]` line to the synthesis page.
4. Contradictions: same entity described differently across pages (counts, versions, dates, endpoints, names). Recheck values known to repeat (for example stream counts, prices).
5. Stale: `updated:` older than 90 days AND the page has time-sensitive words (current, latest, recent, state-of-the-art, now), year literals two or more years old, or old version numbers/endpoints. Cohort exemption for pages carrying an explicit "archived, frozen as of <date>" qualifier. Early-warn for cohorts about to cross 90 days.
6. Dated update sections in bodies (`## [Month] ...`, `## <Month> \d+`, `**<Month> \d+ update`): journal entries that belong in `log.md`; offer to integrate in place.
7. Index drift: page missing from `index.md`, or index line whose target is gone.

## Info
8. Missing concept pages: a `[[slug]]` (or repeated term) referenced 3+ times with no page. Carry over unresolved items from the previous report (for example `superset`).
9. Coverage gaps: `overview.md` Open Questions answerable by a new source; projects with newer merged work than their page reflects.
10. Missing or non-bidirectional links: A links to B but B never mentions A, or two pages discuss one entity without linking.
11. Schema gap: audit-related footnotes exist in pages but `schema.md` has no citation convention (report once; propose adding `wiki-ingest/references/citations.md` content).
