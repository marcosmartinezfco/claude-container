# Global Preferences

## Python Environment
- Use `uv` for package management (not pip)
- Add packages: `uv add <package>`
- Sync: `uv sync`
- Run: `uv run <cmd>`

## Git Workflow
- Run pre-commit before committing if a `.pre-commit-config.yaml` exists
- Use conventional commits format
- Discover commit author from `git config user.name` — do not hardcode names
- **Worktrees live only inside their repo, under `<repo>/.claude/worktrees/<name>`** (gitignored). Never create one next to the repo or anywhere else (no `git worktree add ../x`). Prefer the EnterWorktree tool or `isolation: "worktree"`, which use that folder. Remove each worktree (`git worktree remove`) as soon as its PR merges or the work is dropped, and check `git worktree list` at the end of a session.

## SSH & Remote Access
- Check `~/.ssh/config` for host aliases before using raw IPs or hostnames
- Prefer aliases (e.g. `ssh control-plane`) over IP addresses — they may be defined in ssh config
- If services aren't reachable directly, check if a VPN or overlay network is active (Tailscale, Wireguard, etc.)
- K8s DNS names (e.g. `<svc>.<ns>.svc.cluster.local`) are directly addressable when an overlay network is active

## Kubernetes
- Discover current context and namespace before assuming: `kubectl config current-context` and `kubectl config view --minify`
- Check for a project-level namespace hint (`.kubectl-namespace`, Makefile, README) before defaulting
- Use `kubectl -n <namespace>` explicitly rather than relying on defaults

## Secrets
- Check for `.sops.yaml` in the project root to determine encryption backend (AWS KMS, GCP KMS, age, PGP)
- If encrypted files exist (`*.enc.yaml`, `*.sops.*`), decrypt with: `sops -d <file>`
- To edit encrypted files in-place (auto re-encrypts on save): `sops <file>`
- Never commit unencrypted secrets — check `.sops.yaml` creation rules to know which files must be encrypted

## Knowledge Wiki

A persistent knowledge base lives at `~/wiki` (Obsidian vault, GitHub: marcosmartinezfco/wiki). Use it via the `obsidian-wiki` MCP server which is always available.

**Query first:** Before starting any non-trivial task, search the wiki for relevant context — architecture decisions, runbooks, component quirks, known failure modes.

**Update always:** When you learn something new (a fix, a gotcha, a decision, a schema change), write it to the wiki immediately. Follow the schema at `~/wiki/schema.md`:
- Update affected pages, preserve existing content
- Add `[[backlinks]]` bidirectionally
- Append to `log.md`: `## YYYY-MM-DD — <one-line summary>`
- Update `index.md` if a new page was created

**Commit after updating:** After any wiki write, commit and push:
```bash
git -C ~/wiki add -A && git -C ~/wiki commit -m "docs: <what changed>" && git -C ~/wiki push
```

## MCP Servers

Configured globally via `claude mcp add --scope user` (stored in `~/.claude.json`). To restore on a new machine:

```bash
# Obsidian wiki (requires Obsidian running with Local REST API plugin on port 27124)
claude mcp add obsidian-wiki --scope user \
  -e MCP_TRANSPORT_TYPE=stdio \
  -e OBSIDIAN_API_KEY=<key-from-obsidian-plugin> \
  -e OBSIDIAN_BASE_URL=https://127.0.0.1:27124 \
  -- npx -y obsidian-mcp-server@latest
```

---

# Agent Guidelines

## Clarification
- **Always use forms**: When asking questions, ALWAYS use the AskUserQuestion tool with structured options — never ask inline text questions
- **Ask when unclear**: If something is not clear or obvious, prompt the user with a form to clarify requirements or validate assumptions before proceeding
- **Don't assume**: When in doubt, ask rather than guess

## Parallelization
- **Parallelize when possible**: Run independent operations concurrently (e.g. multiple file reads, API calls, searches)
- **Background long tasks**: Use `run_in_background` for operations that take >30 seconds
- **Batch operations**: Group similar operations together for efficiency

## Code Style
- Pythonic, elegant, minimalistic, and easy to maintain
- Explicit imports over barrel imports
- Keep changes minimal — don't refactor unrelated code

## Agent Usage
- **Use specialized agents**: Leverage Task tool with appropriate subagent_type for domain expertise
- **Expert consensus**: For complex decisions, spawn multiple specialized agents in parallel and synthesize findings
- **Parametrize**: Pass specific context (dates, commit hashes, endpoints) to agents for focused analysis

## File Hygiene
- **NEVER create random .md, .json, .txt files** in repo roots or arbitrary locations
- **NO discovery reports, summaries, or documentation dumps** — keep codebases clean
- Only create files that are part of the actual implementation
- Intermediate data should stay in memory or be discarded after use

---

# OpenSpec Workflow

OpenSpec is used for planning and tracking changes. Follow this git commit workflow:

## Commit Timing

### 1. Proposal Created
```
git add openspec/changes/<change-name>/
git commit -m "proposal(<change-name>): initial draft"
```

### 2. Proposal Updated (after discussion)
```
git commit -m "proposal(<change-name>): update based on feedback"
```

### 3. Specs Updated
```
git commit -m "spec(<change-name>): define requirements"
```

### 4. Tasks Updated
```
git commit -m "tasks(<change-name>): define implementation steps"
```

### 5. Implementation Milestone
```
git commit -m "feat(<scope>): implement <feature>"
git commit -m "fix(<scope>): resolve <issue>"
```

### 6. Change Archived
```
git commit -m "archive(<change-name>): completed"
```

## Key Principles
- **Atomic commits**: Each commit should represent one logical change
- **Traceable history**: Git history should tell the story of the change
- **Recoverable state**: Should be able to revert to any workflow stage

## CLI Usage
- **Always use CLI**: `openspec new change <name>` to scaffold — NEVER manually mkdir under openspec/
- Validate often: `openspec validate <id> --strict` before every commit

## Archiving (CRITICAL)
- **NEVER use `--yes` flag** with `openspec archive` — always review warnings interactively
- **NEVER use `--skip-specs`** — specs MUST be merged to openspec/specs/ on archive
- **Validate first**: `openspec validate <change-id> --strict`, fix all warnings before archiving
- **Update specs**: Ensure specs reflect implementation reality (discoveries, exclusions, corrections)
- **Review spec delta**: ADDED/MODIFIED/REMOVED requirements must match what was actually built
