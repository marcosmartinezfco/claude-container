---
name: claude-config-in-repo
description: "Global Claude config lives in the claude-container repo (config/), ~/.claude links to it; the old gist sync is retired"
metadata:
  node_type: memory
  type: project
  originSessionId: f5790be3-7165-478f-a09f-343946ba83e1
  modified: 2026-11-25T21:41:42.580Z
---

Since 2026-11-25 the global Claude setup lives in `~/geek/claude-container/config/` (`CLAUDE.md`, `settings.json`, `agents/`, `skills/`), repo `marcosmartinezfco/claude-container` (renamed from claude-skills). `~/.claude/{CLAUDE.md,settings.json,agents,skills}` are symlinks created by `install.sh`. The gist-sync hooks and skill were removed: backup is `git commit && git push` in that repo. `~/.claude.json` (MCP servers, API keys) is NOT in the repo; its only backup is the secret gist `3330082c4ff6e8873aaa3331fbab580f` (manual sync, owner chose to keep it; never put it in a repo or the wiki). Owner prefers no backup copies lying around on the Mac.

The claude-box container ([[claude-box]]) mounts `config/` read-only and cannot edit `config/` or `.devcontainer/`.

**Why:** one copy shared by the Mac terminal and the box, versioned in git, instead of gists plus unbacked agents.

**How to apply:** edit global config on the Mac (either path, same file) and commit in claude-container. Never recreate gist-sync hooks. Agents push branches and open PRs; the owner merges.
