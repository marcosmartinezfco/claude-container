## Why

Claude runs unattended on the Mac, driven from the phone via herdr. A mistake can damage anything in `$HOME`. Running it in an isolated container limits the blast radius to the folders we choose to share.

## What Changes

- Add a `.devcontainer/` (Dockerfile, `devcontainer.json`, `managed-settings.json`) defining `claude-box`.
- Image ships Claude Code, OpenSpec, uv, fish, gh, sops, git, herdr-core and Tailscale.
- Mounts: `~/geek` (same path) and `~/wiki` read-write; global `~/.claude` config (CLAUDE.md, settings.json, agents, skills) read-only. Never `$HOME` or the Docker socket.
- GitHub access through a fine-grained token dedicated to the box, from an uncommitted env file. No cloud (AWS/KMS) credentials, so sops decryption is not available in the box.
- A writable named volume holds the box's own `~/.claude` state (login, sessions) so rebuilds keep it.
- Claude runs with `--dangerously-skip-permissions` inside the box only; managed settings enforce rules no repo can override.
- The box joins the tailnet as `claude-box` and runs a key-only sshd, mirroring the Mac's hardening. Rules in the `tailscale` repo's `policy.hujson` allow only `iphone` and `mac` in on port 22 and block the box from reaching other tailnet devices. No ports are published on the Mac.
- herdr on the Mac and phone adds `claude-box` as a machine.
- The current Mac setup is not changed.

## Capabilities

### New Capabilities
- `claude-box`: isolated container image, mounts and runtime rules for running Claude Code.
- `box-access`: reaching the box over Tailscale and driving it from herdr.

### Modified Capabilities

## Impact

- New files under `.devcontainer/` in this repo.
- Tailscale policy file (admin console): new tag and ACL rules.
- herdr machine list on Mac and phone.
- Requires Docker Desktop running and the Mac awake.
- Deferred: renaming the repo to `claude-container`, moving global config into it, Superpowers skills, restricting Mac SSH to Tailscale.
