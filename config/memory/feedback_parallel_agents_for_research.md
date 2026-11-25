---
name: feedback-parallel-agents-for-research
description: "For broad, open-ended research/audit tasks (e.g. \"check all the skills/agents/patterns we have\"), spin up multiple parallel subagents rather than doing it all sequentially in the main thread."
metadata: 
  node_type: memory
  type: feedback
  originSessionId: 029d1993-f90e-4895-adbf-dc1066bd6142
---

When a task is a broad survey across many independent areas (e.g. auditing ~/.claude agents, skills, plugin configs), prefer spawning multiple Agent calls in parallel (single message, multiple tool_use blocks) to divide the investigation, rather than running everything sequentially via Bash/Read in the main thread.

**Why:** User explicitly said "you can spin up multiple agents if you want to parallelize" after watching a config-audit task (analyzing Claude Code agents/skills/plugins in `~/.claude`) run entirely as sequential Bash/Read calls in the main thread. This reinforces the general "Parallelize when possible" rule in the global CLAUDE.md, but specifically calls out that open-ended research/audit tasks are a good fit for delegating to parallel subagents, not just independent tool calls within one turn.

**How to apply:** When a task naturally splits into independent investigative threads (e.g. "audit agents" + "audit skills" + "audit MCP servers" + "audit settings/hooks"), consider dispatching them as parallel Agent calls (e.g. general-purpose or Explore) instead of defaulting to solo sequential exploration — even though the global default posture is "don't spawn agents unless asked," this user has signaled a preference for reaching for parallel agents on this class of task. Still fine to do quick, narrow lookups directly.
