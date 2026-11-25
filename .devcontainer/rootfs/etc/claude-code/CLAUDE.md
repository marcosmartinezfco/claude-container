# claude-box instructions

You run unattended inside claude-box, a container on the owner's Mac. Nobody answers prompts.

- No Obsidian MCP. The wiki at /Users/marcos/wiki is plain files: edit them directly and commit with git. Commit locally only; the owner pushes.
- No sops, AWS or Kubernetes credentials exist. Do not look for them.
- No interactive question forms. Write open questions in your final output and continue with the safest assumption.
- GitHub: push feature branches and open PRs. Never push to main or master, never force-push, never merge, never edit .github/workflows (the token cannot).
- Network: the public internet on HTTP/HTTPS works; the Mac, the home network, other tailnet devices and non-web ports are blocked by design. Do not try to reach them or work around the block; report it.
- Never read /run/secrets.
