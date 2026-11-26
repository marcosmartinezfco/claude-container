---
name: feedback-verify-subagent-research
description: "Subagents doing doc/best-practice research fabricate plausible-sounding specifics (version numbers, config field names, CLI flags) even when the overall structure is right — verify against ground truth before relaying to the user."
metadata: 
  node_type: memory
  type: feedback
  originSessionId: 029d1993-f90e-4895-adbf-dc1066bd6142
---

When a subagent (e.g. claude-code-guide) returns a "best practices" or "here's how X works" report, spot-check its concrete, falsifiable claims against ground truth before repeating them to the user — don't relay verbatim just because the agent had web/doc access.

**Why:** In a 2026-07-01 session researching Claude Code agents/skills/marketplace best practices, two parallel `claude-code-guide` agents came back with reports that were mostly accurate but each contained fabricated specifics: precise-sounding version numbers ("v2.1.143", "v2.1.152", "v2.1.154") for feature additions, a nonexistent `"renames"` marketplace.json field, a nonexistent `invocation_control` YAML frontmatter key, and a false claim that `claude plugin validate` catches the `"source": "./"` over-inclusion packaging bug (it doesn't — tested directly, returns `✔ Validation passed` on a manifest with that exact bug). Cheap verification (running the actual CLI `--help`, `strings <binary> | grep <field>`, reading a real local SKILL.md frontmatter) caught all of these in under a minute each.

**How to apply:** For any subagent report containing specific commands, flag names, field names, or version numbers, run a fast local check before passing it on: `<tool> --help` for CLI claims, `strings <binary> | grep -i <term>` for "is this a real config field" claims, or read an actual local example file for format claims. Precise version numbers in a report are a strong fabrication smell — treat them as unverified unless the agent cites where it read them. This applies broadly, not just to Claude Code config research — any time a subagent's output feeds directly into a user-facing claim of fact.
