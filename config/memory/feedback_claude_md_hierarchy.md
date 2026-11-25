---
name: CLAUDE.md Hierarchy
description: Global CLAUDE.md holds all common rules; per-repo CLAUDE.md files add only repo-specific extras. Never duplicate content.
type: feedback
originSessionId: 3f886181-c214-4343-ab2d-861fb7b5edd0
---
Global `~/.claude/CLAUDE.md` is always loaded first and contains all cross-project rules (git workflow, Python env, SSH patterns, secrets, agent guidelines, OpenSpec workflow). Per-repo `CLAUDE.md` files add only what is specific to that repo — stack details, commands, code structure, architecture notes.

**Why:** We refactored 4 project CLAUDE.md files to remove ~70% duplication. Common sections (Agent Guidelines, OpenSpec commit workflow, K8s patterns, SOPS) now live only in the global file.

**How to apply:** When working in any project repo, do not add content to the repo CLAUDE.md that already exists or belongs in the global CLAUDE.md. If something applies to multiple repos, it goes global. Per-repo files should be short — stack-specific commands, folder layout, conventions unique to that repo.
