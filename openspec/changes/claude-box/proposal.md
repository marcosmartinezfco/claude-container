## Why

Claude runs unattended on the Mac, driven from the phone via herdr. A mistake or a prompt injection can damage anything in `$HOME`, read every credential on disk, and plant code that later runs on the Mac. Running it in an isolated container limits the blast radius to the folders we share and the network destinations we allow.

## What Changes

- Add `.devcontainer/` (`devcontainer.json` pointing at `compose.yaml`, `Dockerfile`, entrypoint, firewall script, `managed-settings.json`, sshd config, `authorized_keys`) defining `claude-box`.
- Image ships Claude Code, OpenSpec, uv, fish, gh, git, herdr-core and Tailscale; no sudo, setuid bits stripped, base image pinned by digest, Claude Code pinned with auto-update off.
- Hardened runtime: all capabilities dropped (network capabilities only during firewall setup, then dropped), no new privileges, read-only root filesystem, resource limits, default-deny egress firewall that blocks the Mac, the LAN and IPv6 except an allowlist.
- Mounts: all of `~/geek` and `~/wiki` at their Mac paths, read-write, with read-only overlays on paths that execute on the Mac (`.git/hooks`, `.git/config`, `.claude`, `.vscode`, `.envrc`, `.pre-commit-config.yaml`, `.devcontainer`, `~/wiki/.obsidian`); the global `~/.claude` config read-only. **Prerequisite:** the terraform repo's `ci-plan-apply` change has removed `.env` and `*.tfvars` secrets from `~/geek`; until then the box must not see them.
- GitHub: a fine-grained token for all repos (accepted risk: no branch protection on GitHub Free; agents push branches only, per AGENTS.md), no Workflows or admin permission, mounted read-only as a file. Never an environment variable.
- Network access: the box joins the tailnet as tagged device `claude-box`; only `iphone` and `mac` reach its unprivileged sshd; it reaches no tailnet device. herdr on the Mac and phone adds it as a machine.
- Box-only Claude instructions: no Obsidian MCP (wiki through files and git), no sops/AWS/kube, no interactive forms, push only to allowed repos.

## What changes on the Mac, and how to undo it

- New: `~/.config/claude-box/gh_token` (0600); a `Host claude-box` entry in `~/.ssh/config`; `claude-box` in herdr's machine list; empty placeholder overlay paths created in repos that lack them; global `core.hooksPath` pointing outside shared folders; Docker Desktop "start at login"; `pmset -c sleep 0`.
- Undo: `docker compose down`, remove the named volumes, delete the token file, the ssh-config entry and the herdr machine, `git config --global --unset core.hooksPath`, revert the policy change in the `tailscale` repo, remove the device in the Tailscale console.
- Not changed: the Mac's `~/.claude`, gist sync, and the Mac's own herdr-core.

## Capabilities

### New Capabilities
- `claude-box`: container image, mounts, credentials and runtime guardrails for running Claude Code.
- `box-access`: reaching the box over Tailscale and driving it from herdr.

### Modified Capabilities

## Impact

- New files under `.devcontainer/` in this repo.
- `tailscale` repo: tag owner, host and ACL rules with tests.
- Depends on `ci-plan-apply` (terraform repo) for removing secrets from `~/geek`.
- Requires Docker Desktop running and the Mac awake.
- Deferred: renaming the repo to `claude-container`, moving global config into it, Superpowers skills, restricting the Mac's own SSH to Tailscale.
