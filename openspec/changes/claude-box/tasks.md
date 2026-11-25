## 1. Go/no-go spike

- [x] 1.1 Linux arm64 herdr-core build and install method. Done 2026-11-24: `releases.herdr.dev/core/latest.json` lists `linux-aarch64` for 0.1.22 (generation 1); pinned by sha256 in the Dockerfile. Check: `hc --version` prints 0.1.22 in the image.
- [x] 1.2 Firewall and privilege drop on Docker Desktop arm64 (Docker 29.5.2, trixie-slim; caps NET_ADMIN, NET_RAW, SETUID, SETGID, SETPCAP). Check: after `setpriv`, CapEff/CapBnd 0, NoNewPrivs 1, `iptables -F` denied.
- [x] 1.3 SSH port: moot, a non-root process binds port 22 in the container. Check: bind test as uid 1000 with `--cap-drop ALL`.

## 2. Prerequisites on the Mac

- [x] 2.1 devcontainer CLI installed (0.91.0). Not needed in the end: the box is started with `docker compose`.
- [x] 2.2 Docker Desktop start at login: not needed, the owner starts Docker Desktop and the box by hand.
- [x] 2.3 `pmset -c sleep 0`. Check: `pmset -g custom` shows `sleep 0` on AC (already set).
- [x] 2.4 Fine-grained GitHub token (all repositories; Contents + Pull requests; no Workflows/Administration) at `~/.config/claude-box/gh_token`, mode 0600. Check: authenticates as the owner, expires 2027-11-24, Actions secrets refused.

## 3. Image

- [x] 3.1 `.devcontainer/Dockerfile`: Debian trixie-slim and uv by digest, user `claude`, Claude Code 2.1.331, OpenSpec 1.3.1, gh, fish, git, OpenSSH, Tailscale, herdr-core seed, tini; no sudo; setuid stripped; image `PATH` system dirs only. Check: build succeeds, `find / -xdev -perm /6000 -type f` empty.
- [x] 3.2 Firewall script: public TCP 80/443, DNS to Docker's resolvers, Docker host/private/tailnet/multicast rejected, IPv6 rejected, fail closed. Check: shellcheck clean; public site reachable, Mac/LAN/tailnet/`github.com:22` blocked.
- [x] 3.3 Entrypoint and supervisor: firewall as root, then `setpriv` drop; tailscaled as its own user; sshd and herdr-core as `claude`; root scripts pin `PATH`. Check: `docker logs claude-box` shows firewall active, healthcheck passes.
- [x] 3.4 `/etc/claude-code/managed-settings.json` (bypass mode, deny rules, `allowManaged*Only`, telemetry off) and the box `CLAUDE.md`. Check: root-owned and read-only in the image.
- [x] 3.5 sshd config (loopback only, keys only, no forwarding, `UsePAM no`, root-owned `AuthorizedKeysFile`) and `authorized_keys` (herdr-mobile and the Mac's key, no `from=`). Check: `sshd -t` passes as non-root; password login refused.

## 4. Container

- [x] 4.1 `.devcontainer/compose.yaml`: hardening flags, tmpfs, named volumes, same-path mounts of `~/geek` and `~/wiki`, read-only `.git/hooks` and `.obsidian`, masked `dbt/.env`, the four `~/.claude` items, secrets folder. Check: `docker compose ... up -d --build` gives `healthy`.
- [x] 4.2 `.devcontainer/devcontainer.json` for editors only. Check: file present.
- [x] 4.3 Read-only overlays as a static list in compose (simplified: no generator). Check: `touch .git/hooks/x` fails in the box.
- [x] 4.4 Claude auth: logged in with `/login` inside the box (stored in the `claude-box-home` volume, survives rebuilds); `~/.config/claude-box/claude_token` from `claude setup-token` is supported for fresh volumes. Check: `ssh claude-box claude -p "say ok"` replies.

## 5. Verify isolation

- [x] 5.1 Every `claude` process has zero capabilities. Check: `CapEff` 0 for sshd, herdr-core, supervisor.
- [x] 5.2 Read-only root filesystem and config. Check: `touch /etc/x` fails.
- [x] 5.3 Egress policy. Check: example.com and pypi.org reachable; `host.docker.internal:27124`, 192.168.50.1, the Mac's tailnet IP and `github.com:22` blocked.
- [x] 5.4 Root never runs agent-planted binaries (security review exploit). Check: planted `jq`/`pgrep`/`sleep`/`id`/`setpriv`/`dig`/`curl` in `~/.local/bin` never ran during root healthcheck.
- [x] 5.5 Files written by the box are owned by the Mac user; git works. Check: a test file appeared on the Mac owned by `marcos`.
- [x] 5.6 Rebuild keeps state. Check: after `up -d --build`, still on the tailnet and SSH sees the same host key.
- [x] 5.7 Deny rules hold under bypass mode. Check: `gh repo delete …` and `gh api -X DELETE …` reported as permission denials (2026-11-25); the `gh api` patterns were fixed to match with no argument before `-X`. Git identity copied from the Mac's `~/.gitconfig` (name, email) so box commits carry the owner as author.

## 6. Network and herdr

- [x] 6.1 Policy in the `tailscale` repo: `tag:claude-box`, `iphone`/`mac` → `tag:claude-box:22`, tests both directions. Check: marcosmartinezfco/tailscale#4 tests passed, merged.
- [x] 6.2 Join with a one-use tagged key from `~/.config/claude-box/ts_authkey`. Check: `tailscale status` on the Mac lists `claude-box` (100.65.253.22, tagged).
- [x] 6.3 SSH from the Mac. Check: `ssh claude-box` logs in as `claude`, `hc --version` prints 0.1.22 (`Host claude-box` added to `~/.ssh/config`, backup `config.bak-20261124`).
- [x] 6.4 herdr connected to `claude-box` (core shows a live holder). Check: `hc server status` reports `live: 1`.
- [ ] 6.5 Add `claude@claude-box` in the herdr iPhone app. Check: start an agent from the phone, close the app, reopen: still running.

## 7. Full workspace

- [x] 7.1 All of `~/geek` mounted; `dbt/.env` masked. Check: `stat -c %s ~/geek/dbt/.env` in the box prints 0.

## 8. Day-2 operations

- [x] 8.1 README in the repo: start/stop/rebuild/fresh-start commands, secrets folder, where the volumes live, how to add a repo's hooks overlay. Check: README present.
- [x] 8.2 Clean up test images (`claude-box:base`, `claude-box:dev`, `claude-box-lint`). Check: `docker image ls` shows only `claude-box:latest`.

## 9. Document

- [ ] 9.1 Wiki: `components/claude-box.md`, links from `macbook`, `tailscale`, `terraform-ci`, `index.md`, `log.md`. Check: committed and pushed in `~/wiki`.
