## Context

Claude runs on the Mac under herdr-core and is driven from the herdr iPhone app, which logs in over SSH (Tailscale, `iphone` → `mac:22` only) and runs `hc connect`. Anything Claude does runs as the Mac user with full access to `$HOME`. Docker Desktop is installed. The tailnet policy lives in the `tailscale` repo; device settings in the OpenTofu workspace `terraform/workspaces/tailscale`. The gh token is in the macOS Keychain; sops uses AWS KMS.

## Goals / Non-Goals

**Goals:**
- An always-running container that can only touch `~/geek` and `~/wiki` on the Mac.
- Reachable from the phone and the Mac through herdr, exactly like the Mac is today.
- Claude unattended inside, with guardrails a repo cannot loosen.

**Non-Goals:**
- Changing the Mac's Claude setup, gists or herdr-core.
- Moving config into this repo, renaming it, adding Superpowers (later changes).
- Cloud or Kubernetes credentials; sops decryption.
- Restricting the Mac's own SSH to Tailscale.

## Decisions

**Dev container spec, run headless.** `.devcontainer/devcontainer.json` + `Dockerfile`, started with the `devcontainer` CLI and `--restart unless-stopped` in `runArgs`. Alternative: plain `compose.yaml`; rejected because the dev container spec is the standard and editors can attach to it too.

**Tailscale inside the box, userspace networking.** `tailscaled --tun=userspace-networking` with state in a named volume; inbound tailnet connections reach the box's local sshd. No `NET_ADMIN`, no `/dev/net/tun`, no published ports. First join is an interactive `tailscale up` login; key expiry is then disabled in the OpenTofu workspace, as for `mac`. Alternative: kernel TUN mode; rejected, it needs extra privileges for no gain here.

**OpenSSH in the box, not Tailscale SSH.** herdr authenticates with its own key; mirroring the Mac keeps one model. `sshd` with the Mac's hardening (keys only, no root, `AllowUsers`). `authorized_keys` is committed in `.devcontainer/` (public keys only): the `herdr-mobile` key restricted with `from=` to the iPhone's tailnet addresses, plus the Mac's key for the desktop app.

**Policy as code.** In the `tailscale` repo: host `claude-box` pinned by IP (repo convention), rules `iphone` and `mac` → `claude-box:22`, tests that `claude-box` is denied to `mac` and `iphone`. Since the policy is default deny, adding no rule with `claude-box` as source contains it.

**Home volume plus read-only overlays.** A named volume holds `/home/<user>` (Claude login, `~/.claude.json`, sessions, history). On top, read-only bind mounts of the Mac's `~/.claude/CLAUDE.md`, `settings.json`, `agents/`, `skills/`. `~/geek` and `~/wiki` are bind-mounted at their Mac absolute paths (`/Users/<user>/...`) so per-project memory and absolute paths match.
- Scope: `~/geek` and `~/wiki` are writable (both git repos, recoverable); config is read-only so the box cannot rewrite its own rules.

**GitHub via a dedicated token.** A fine-grained token limited to the user's repos (contents, pull requests), in `.devcontainer/.env` (gitignored), exported as `GH_TOKEN`. Git identity via `containerEnv`. Scope: push branches and open PRs; branch protection stops merges to `main` where enabled.

**Unattended mode in managed settings.** `/etc/claude-code/managed-settings.json` in the image sets `permissions.defaultMode: bypassPermissions` and deny rules (force-push, `git push` to `main`, `rm -rf /`). Managed settings outrank user and project settings, so a repo cannot override them.

**herdr-core installed in the image, pinned.** Same version as the Mac (0.1.21) if a Linux build is available; otherwise let the herdr app install it over SSH on first connect.

## Risks / Trade-offs

- [Mac `settings.json` has Mac-only hooks (gist sync)] → They only fire when Claude edits `settings.json`/`CLAUDE.md`, which are read-only in the box. Verify no hook errors on start.
- [Deny rules may not apply in bypass mode] → Verify in tasks; fall back to a PreToolUse hook in managed settings if they don't.
- [No Obsidian MCP in the box] → Wiki skills edit `~/wiki` files and use git directly. Reaching Obsidian would need a path back to the Mac, which this design avoids.
- [Docker Desktop file sharing is slower on large repos] → Measure on the largest repo; acceptable for agent work.
- [Box and Mac edit the same repo at once] → Convention: one agent per repo at a time.
- [Pinned tailnet IP changes if the box re-registers] → Fails closed; update the IP in the policy repo.
- [Mac sleeps] → Same constraint as today (see wiki `macbook`).

## Migration Plan

Additive: build and start the box, join the tailnet, merge the policy PR, add the machine in herdr. Rollback: `docker rm -f claude-box`, delete its volumes, remove the device in the console, revert the policy PR. The Mac is untouched throughout.

## Open Questions

- Does herdr-core ship a Linux build, and does it run without systemd (started from the entrypoint)?
- Can the herdr iPhone app add `claude-box` with an existing key, or does it need to install one on first login?
- Which repos should the GitHub token cover: all, or a list?
