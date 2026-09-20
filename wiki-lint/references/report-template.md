# Report template: maintenance/lint-YYYY-MM-DD.md

Match `maintenance/lint-2026-08-04.md`. Omit empty sections only if you write "None found." for the ones that matter (contradictions, stale).

```markdown
---
tags: [lint, maintenance]
updated: YYYY-MM-DD
---

# Lint Report — YYYY-MM-DD

Scope: <directories checked, page count>. Exclusions per [[lint-YYYY-MM-DD-previous]].

## Summary
- 🔴 Errors: N
- 🟡 Warnings: N
- 🔵 Info: N

## 🔴 Missing Frontmatter
- [[page]] — missing `updated:`
  Fix: ...

## 🔴 Broken Links
- [[page]] references `[[missing]]` — no such page
  Fix: create the page or unlink

## 🟡 Orphan Pages
## 🟡 Contradictions
- [[page-a]] says: "..."
- [[page-b]] says: "..."
  Recommendation: ...
## 🟡 Stale Claims
## 🟡 Dated Update Sections
## 🔵 Missing Concept Pages
## 🔵 Coverage Gaps
## 🔵 Missing Cross-References
```

The emoji are part of the wiki's existing report format; keep them in the report file only.
