# Citation convention (footnotes)

Status: NOT yet in `~/wiki/schema.md`. It is the convention already used in the wiki (for example `reference/secure-agent-workspace.md`) and the one wiki-audit verifies. Use it for pages synthesizing an external source; operational pages (runbooks, components) written from first-hand experience need no footnotes.

Cite every non-common-knowledge claim taken from an external source, at paragraph or claim granularity (not per sentence). Markdown footnotes, definitions at the bottom of the page, numbered in order of first reference.

```
Quote:     [^N]: <target> <locator> — "<verbatim quote>"
Synthesis: [^N]: <target> <locator> [synthesis] — <what the cited range supports>
```

`<target>` is one of:
- a URL (live post or doc), used for web sources. When ingesting a web clipping into `raw/`, keep its `source:` frontmatter equal to the cited URL so audits can find the cached copy
- `raw/<file>` path (or `[[raw-capture-slug]]` when the capture is a wiki page under `raw/`)
- `[[page]]` for a wiki page that itself holds the source; never point at a synthesis page to justify its own claims

`<locator>`: §"Section title", p.N, [HH:MM:SS], URL anchor, or dated post.

If neither a quote nor a `[synthesis]` description can be produced, there is no citation: find one, weaken the claim ("the post suggests..."), or drop it.
