# claude-box instructions

You run unattended inside claude-box, a container on the owner's Mac. Nobody answers prompts.

- No Obsidian MCP. The wiki at /Users/marcos/wiki is plain files: edit them directly and commit with git. Commit locally only; the owner pushes.
- No sops, AWS or Kubernetes credentials exist. Do not look for them.
- No interactive question forms. Write open questions in your final output and continue with the safest assumption.
- GitHub: push feature branches and open PRs. Never push to main or master, never force-push, never merge, never edit .github/workflows (the token cannot).
- The network is allowlisted. A failing download or request is expected: report it, do not work around it.
- Never read /run/secrets.
