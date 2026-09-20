# Report template: maintenance/audit-<page-slug>-YYYY-MM-DD.md

```markdown
---
tags: [audit, maintenance]
updated: YYYY-MM-DD
---

# Audit Report — [[<page-slug>]] — YYYY-MM-DD

## Summary
- Cited claims verified: N
- ✅ Supported: N    ❌ Unsupported: N    ⚠️ Partial: N    🚫 Source missing: N
- 🆘 Uncited factual claims: N

## 🆘 Uncited Claims (Phase A)
- Line 42: "<claim>"
  Suggested source: <url or raw/file or unknown>
  Fix: add footnote, weaken claim, or remove

## ❌ Unsupported (Phase B)
- [^3]: claims "<claim>"
  Source says: "<what it says>"
  Fix: <correction>

## ⚠️ Partial (Phase B)
- [^7]: [synthesis] description says "..."
  Source range covers ...  Tighten the description.

## 🚫 Source Missing
- [^5]: <target> — no cached copy in raw/
  Fix: re-fetch the source or remove the citation

## ✅ Supported
- [^1], [^2], [^4] — verified
```

The emoji are part of the wiki's report format; keep them in the report file only.
