# Page templates (real wiki layout)

Frontmatter is always `tags` + `updated` (see `~/wiki/schema.md`). `sources: [...]` is optional. No `title:` field; the H1 is the title. Headings: H1 once, H2 sections, H3 subsections.

| Directory | Use for | Suggested tags |
|-----------|---------|----------------|
| `components/` | one page per service or project | `[component, <tech>]` |
| `architecture/` | cross-component flows, big picture | `[architecture, <area>]` |
| `decisions/` | why X over Y (name pages `why-<x>`) | `[decision, <area>]` |
| `runbooks/` | procedures for known failures | `[runbook, <component>]` |
| `reference/` | schemas, tables, tool behavior, source syntheses | `[reference, <topic>]` |
| `housing/` | personal, non-infra topic | `[housing, <topic>]` |
| `raw/` | untouched source captures (clippings keep clipper fields, but still need `updated:`) | `[raw, <topic>]` |
| `maintenance/` | lint and audit reports only (see wiki-lint, wiki-audit) | `[lint, maintenance]` |

## component

```markdown
---
tags: [component, <tech>]
updated: YYYY-MM-DD
---

# <name>

<one-paragraph what and why, with [[links]]>

## Configuration
## Interfaces
## Gotchas
## Related
- [[page]] — <relationship>
```

## runbook

```markdown
---
tags: [runbook, <component>]
updated: YYYY-MM-DD
---

# Runbook: <symptom>

## Symptom
<exact error text in a code block>

## Root Causes
## Diagnosis
## Fix
## Related
```

## decision

```markdown
---
tags: [decision, <area>]
updated: YYYY-MM-DD
---

# Why <choice>

## Context
## Options Considered
## Decision
## Consequences
```

## reference synthesis of a source

```markdown
---
tags: [reference, <topic>]
sources: []
updated: YYYY-MM-DD
---

# <topic>

**Raw source:** [[raw-capture-slug]]  (or the URL)

<synthesis in your own words, footnoted per citations.md>

## Related
```

## index.md line

`- [[slug]] — <one-line summary, ≤ ~15 words, no dates or status>`

## log.md entry (top of file, under `# Wiki Log`)

```
## YYYY-MM-DD ingest | <area>: <one-line summary>
Pages written: ...
Pages updated: ...
Source: ...
```
