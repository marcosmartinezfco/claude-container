# OpenSpec commit cheat sheet (from ~/.claude/CLAUDE.md)

| Stage | Message | Stage files |
|---|---|---|
| Proposal scaffolded | `proposal(<change>): initial draft` | `openspec/changes/<change>/` |
| Proposal revised | `proposal(<change>): update based on feedback` | same |
| Specs written | `spec(<change>): define requirements` | `.../specs/` |
| Tasks written | `tasks(<change>): define implementation steps` | `.../tasks.md` |
| Implementation | `feat(<scope>): <what>` / `fix(<scope>): <what>` | code + tasks.md ticks |
| Archived | `archive(<change>): completed` | archive move + `openspec/specs/` |

Every commit:
1. `pre-commit run` first if `.pre-commit-config.yaml` exists (all commits, including scaffold).
2. `openspec validate <change> --strict` from the `spec(...)` commit onward and before the `tasks(...)` commit. NOT on the scaffold or early `proposal(...)` commits: strict validation fails until at least one spec delta with a `#### Scenario:` exists. For those use `openspec status --change <change>`.
3. End the message with the session attribution line (e.g. `Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>`; use whatever the session reminder specifies).
4. Atomic: one logical change per commit. Author comes from `git config user.name`.
