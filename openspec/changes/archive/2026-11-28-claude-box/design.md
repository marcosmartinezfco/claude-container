## Context

Claude runs on the Mac under herdr-core (0.1.22) and is driven from the herdr iPhone app, which logs in over SSH (Tailscale, `iphone` → `mac:22` only) and runs `hc connect`. Anything Claude does runs as the Mac user with full access to `$HOME`. Docker Desktop (Apple Silicon) is installed. The tailnet policy lives in the `tailscale` repo. `~/geek` currently holds provider secrets (`terraform/.env`, `*.tfvars`, `dbt/.env`); the terraform repo's `ci-plan-apply` change moves them to CI. GitHub is on the Free plan: private repos have no branch protection.

Three reviews (security, architecture, operations) agreed on the decisions below.

## Goals / Non-Goals

**Goals:**
- An always-running container that can only touch `~/geek` and `~/wiki` on the Mac, cannot plant code the Mac executes, and cannot reach the Mac, the LAN or arbitrary internet hosts.
- Reachable from the phone and the Mac through herdr.
- Claude unattended inside, with guardrails the workload cannot loosen.

**Non-Goals:**
- Changing the Mac's Claude setup, gists or herdr-core.
- Moving config into this repo, renaming it, adding Superpowers (later changes).
- Cloud or Kubernetes credentials; sops decryption.
- Restricting the Mac's own SSH to Tailscale.

## Decisions

**Runtime: Docker Desktop, not Podman (decided 2026-11-24).** On macOS both run containers in a Linux VM, so the VM is the main boundary either way. Podman's rootless mode adds a user namespace (container root maps to an unprivileged VM user; Docker offers this only as Enhanced Container Isolation in its Business tier), which only matters after a container escape, against a workload that already runs non-root with no capabilities. Docker Desktop is installed, the firewall/setpriv/port-22 spike passed on it, and it restarts the box after a reboot without extra setup (Podman needs `podman machine` at login and Quadlet/systemd for restart policies; host name `host.containers.internal`). The design stays plain compose plus our entrypoint, so moving to Podman later means re-running the spike, not a rewrite.

**Compose inside `.devcontainer/`.** Started with plain `docker compose -f .devcontainer/compose.yaml up -d --build`; the devcontainer CLI is not used. `devcontainer.json` (`dockerComposeFile`, `overrideCommand: false`) only lets editors attach. The image's entrypoint runs. The hardening options are first-class compose keys (`cap_drop`, `cap_add`, `security_opt`, `read_only`, `tmpfs`, `pids_limit`, `mem_limit`, `cpus`, `restart: unless-stopped`, `healthcheck`, named volumes). Started with `devcontainer up` or `docker compose up -d`. No dev container features (they can add capabilities).

**Image.** Debian slim pinned by digest; architecture from `dpkg --print-architecture`; checksums verified for downloaded binaries; no `curl | sh`. Claude Code pinned, `DISABLE_AUTOUPDATER=1`; updates by rebuild. No sudo, root password locked, setuid/setgid bits stripped. A tiny init (`tini`) plus a supervisor script runs sshd, tailscaled and herdr-core and restarts them.

**Privileges.** Container level: `cap_drop: ALL`, then `cap_add` only `NET_ADMIN`, `NET_RAW`, `SETUID`, `SETGID`, `SETPCAP` (SETPCAP is needed for `--bounding-set=-all`). The entrypoint runs as root only to apply the firewall and start the firewall refresher, then starts every workload process with `setpriv --reuid=box --regid=box --init-groups --bounding-set=-all --inh-caps=-all --no-new-privs` (fails closed with exit 127 if any option fails). `no-new-privileges` is set on the container. Root filesystem read-only; tmpfs for `/tmp`, `/run`, `/var/tmp`. Setuid/setgid bits stripped at build (Debian trixie-slim ships 11 setuid binaries, e.g. `su`, `passwd`, `mount`). No sudo (unlike Anthropic's reference, which grants `sudo init-firewall.sh` and so lets the workload re-run it).
- Verified 2026-11-24 on Docker Desktop 29.5.2 arm64: after `setpriv`, `CapEff` and `CapBnd` are 0, `NoNewPrivs: 1`, `iptables -F` is denied; a later `docker exec -u box` shell has `CapEff: 0` (bounding set still lists the net caps, unusable without root and with no-new-privs).
- Scope: the workload user has no capabilities, no sudo, no setuid helpers. Only `docker exec -u root` from the Mac gets the net caps.

**Egress firewall (as built 2026-11-24).** Owner decision: the box is for development, so the public web is open; what is protected is the Mac and the home network.
- iptables and ip6tables: default DROP on INPUT/OUTPUT/FORWARD, explicit REJECT at the end; loopback and ESTABLISHED,RELATED allowed; all IPv6 rejected.
- DNS (port 53) only to Docker's resolvers: 127.0.0.11 and the upstream read from `/etc/resolv.conf` (192.168.65.7 on Docker Desktop, inside the otherwise blocked VM range; owner-approved).
- REJECT before anything is allowed: `host.docker.internal`/`gateway.docker.internal` (resolved at start), 192.168.65.0/24, 10/8, 172.16/12, 192.168/16, 169.254/16, 100.64/10 (tailnet), 0/8, 224/4, 240/4.
- Then TCP 80 and 443 to anything public; every other port rejected. No allowlist and no refresher: nothing keeps capabilities after start.
- Fails closed; start-up check: `https://api.anthropic.com` reachable, `host.docker.internal` and `github.com:22` not.
- An earlier allowlist version (ipset of Anthropic, GitHub meta CIDRs, npm, PyPI, DERP IPs, refreshed every 10 min by a root loop) was built and tested, then replaced: GitHub and npm were already exfiltration channels, so the allowlist added friction more than protection for this threat model.
- Verified: public sites reachable; Mac (`host.docker.internal:27124`), LAN, tailnet and `github.com:22` blocked.

**Mounts.**
- `~/geek` and `~/wiki` read-write at their Mac absolute paths, so per-project config and memory paths match. Both are git repos, so changes are recoverable.
- Read-only nested bind mounts over `.git/hooks` in each existing repo (static list in `compose.yaml`; new repos need a line) and over `~/wiki/.obsidian`. Simplified for the homelab (2026-11-24): `.git/config`, `.claude`, `.vscode`, `.envrc`, `.pre-commit-config.yaml`, `.devcontainer` are not overlaid; `.git/config` read-only would break `git push -u` (branch tracking is written there). Residual risk: the box could set `core.hooksPath` or add a local pre-commit hook that later runs on the Mac.
- Global Claude config: the Mac's `~/.claude` directory mounted read-only at `/etc/claude-global`, and `CLAUDE.md`, `settings.json`, `agents/`, `skills/` symlinked into the box user's `~/.claude`. Avoids single-file mounts that go stale when the Mac replaces a file by rename.
- Never `$HOME`, never the Docker socket.
- All of `~/geek` is mounted (`ci-plan-apply` removed the terraform secrets; `dbt/.env` is masked by an empty read-only file). Read-only `.git/hooks` per existing repo (static list in compose) and `~/wiki/.obsidian`. From `~/.claude` only `CLAUDE.md`, `settings.json`, `agents/`, `skills/`. Secrets: `~/.config/claude-box/` read-only at `/run/secrets`. Superseded gate: until then only selected repos without secrets are mounted.
- Mac side: no global `core.hooksPath` (it would disable the pre-commit hooks installed in `airflow`, `argocd`, `dbt` and `terraform`); the read-only `.git/hooks` and `.git/config` overlays already stop the box from planting hooks or redirecting the hooks path. Diffs are reviewed before Mac tooling runs in a repo the box touched (residual risk: Makefiles, package scripts and source code itself).

**GitHub token as a read-only file.** Fine-grained token: all of the owner's repositories, Contents and Pull requests read/write, no Workflows, no Administration. It cannot reach repositories owned by another personal account where the owner is only a collaborator (derivada: API 404, HTTPS pull 403); a classic token with only `repo` would, but the owner kept the fine-grained one (2026-11-26): the box commits derivada locally and the owner pushes from the Mac. Port 22 is blocked, so the box's gitconfig rewrites `git@github.com:` and `ssh://git@github.com/` to HTTPS; repo remotes stay SSH for the Mac. Stored on the Mac at `~/.config/claude-box/gh_token` (0600, outside any repo), mounted at `/run/secrets/gh_token`, loaded once with `gh auth login --with-token`; `gh auth setup-git` for pushes. Not an environment variable: env vars show in `docker inspect`, `/proc/*/environ` and every child process.
- Scope: the agent can read it; it can push branches and open PRs on every repo, but cannot change workflow files (no Workflows permission), so it cannot alter what CI runs or exfiltrate CI secrets.
- Accepted risk (decided 2026-11-24, homelab): GitHub Free has no branch protection, so the token can also push straight to `main`, including `tailscale` (policy applied on push) and `terraform` (apply on push). A prompt-injected agent could push a tailnet policy that opens the Mac to the box. The guard is the AGENTS.md rule "push branches and open PRs, never push to `main`, never merge" plus reviewing infra PRs. Revisit with GitHub Pro (branch protection) or by excluding the two infra repos from the token.

**Guardrails in managed settings.** `/etc/claude-code/managed-settings.json` (root-owned, read-only filesystem) sets bypass-permissions mode and deny rules; user and project settings cannot override it. Bash deny rules are advisory (pattern matches are easy to bypass); real enforcement is the token scope, the firewall and the read-only overlays. Whether deny rules apply under bypass mode is verified in tasks.

**Box-only instructions.** A managed `CLAUDE.md` addendum (path verified in tasks): no Obsidian MCP, so the wiki is edited as files and committed with git; no sops, AWS or Kubernetes; no interactive forms, write questions into the output; push only to allowed repos.

**Tailscale.** `tailscaled --tun=userspace-networking` with `--statedir`/`--socket` on its own volume and directory, as a dedicated non-root user whose socket the workload user cannot open (non-root operation is not in Tailscale's primary docs; verified in the image tasks). Joined once with a one-time, pre-authorized, tagged auth key (`tag:claude-box`) passed on the first start only. Tagged devices are not owned by the user login, so no current or future user-based rule grants them access.
- Egress: TCP 443 is open to the public internet (control plane and DERP relays); UDP is blocked, so no direct peer connections and traffic goes through DERP (slower, fine for SSH).
- Auth key: `~/.config/claude-box/ts_authkey` (one-use, tagged, pre-approved), read only while logged out; joined 2026-11-24 as `claude-box` (100.65.253.22). Identity lives in the `claude-box-tailscale` volume, so rebuilds and `down`/`up` keep the device; only deleting the volume needs a new key.
- Policy in the `tailscale` repo: `tagOwners` for `tag:claude-box`; `iphone` and `mac` → `tag:claude-box:22`; no rule with the tag as source; tests asserting accepts and denies.
- Scope: a stolen node key gives only an identity that can reach nothing.

**SSH.** OpenSSH running as the workload user on **port 22**: Docker lets non-root processes bind low ports (it sets `net.ipv4.ip_unprivileged_port_start=0`; set explicitly in compose with `sysctls`), verified 2026-11-24 with `--cap-drop ALL` and no-new-privileges. Port 22 means neither the iPhone app nor the Mac app needs a custom port. `UsePAM no`, keys only, `AllowUsers box`, no TCP, agent or X11 forwarding, `PermitTunnel no`, `SetEnv PATH=/home/box/.local/bin:/usr/local/bin:/usr/bin:/bin` so non-interactive sessions find `hc`. `AuthorizedKeysFile /etc/ssh/authorized_keys/%u`, root-owned, copied in at build: the `herdr-mobile` public key (taken from the Mac's `~/.ssh/authorized_keys`) with `from=` the iPhone's IPv4 and IPv6 tailnet addresses, and the Mac's key. The app's first-login key install is therefore not used.
- Host keys in their own named volume; sshd runs as the workload user, so the agent can read them (it could impersonate the box's SSH server, not reach anything new). Accepted.

**herdr-core.** Linux arm64 build exists (verified 2026-11-24: `releases.herdr.dev/core/latest.json` → 0.1.22, generation 1, targets incl. `linux-aarch64`). Installed by the official script with checksum verification, pinned: `HC_VERSION=0.1.22 HC_INSTALL_DIR=$HOME/.local/bin sh install.sh` into the home volume on first start (it needs only `curl` and `tar`, and links `hc`). The app updates the core within its generation (`app.update_core`), so `hc` must stay on the writable volume, not in the read-only image. State in `~/.local/state/herdr-core/default/` (sockets, `core.json`, `terminals.json`) on the same volume, so rebuilds keep the core identity and do not trigger re-pairing. Started by the supervisor with `hc server start` and watched with `hc server status`, independent of SSH sessions; the app attaches with `ssh claude-box hc connect`. No systemd/logind in the container: the "stops at logout" lingering check reports unknown and does not apply. The Mac app adds it as an ssh-config host (`Host claude-box`); `hc machine add` also accepts `user@host:port`.

**Named volumes.** `claude-box-home`, `claude-box-tailscale`, `claude-box-ssh-hostkeys`, with fixed names so rebuilds reuse them.

## Risks / Trade-offs

- [herdr-core may have no Linux arm64 build] → Go/no-go spike first; without it the herdr design changes.
- [iptables/ipset behaviour in Docker Desktop's VM on arm64] → Spike first; fall back to iptables-legacy.
- [Open public web] → Exfiltration is possible over HTTPS; accepted (GitHub and npm were open anyway). The Mac, LAN and tailnet stay blocked.
- [herdr app may not support a custom SSH port] → Use `tailscale serve` to expose 22 on the tailnet mapped to 2222 (verify in userspace mode).
- [Deny rules may not apply in bypass mode] → Verify; rely on container and token controls regardless.
- [Read-only `.git/config` blocks `git remote add` in the box] → Accepted; commits, branches and pushes still work.
- [Source code itself can carry malicious changes] → Review diffs before running anything on the Mac.
- [Docker Desktop file sharing is slower on large repos] → Accepted for agent work.
- [Box and Mac edit the same repo at once] → One agent per repo at a time.
- [Mac sleeps or reboots] → `pmset -c sleep 0`; Docker Desktop starts at login; FileVault means the box returns only after login.

## Security review findings (2026-11-24)

Reviewer probed the built image in throwaway containers.
- Fixed, verified: root processes inherited `PATH` with the agent-writable `~/.local/bin` first, so a planted binary (e.g. `jq`) ran as root with NET_ADMIN on the next healthcheck or refresh and flushed the firewall. Now the image `PATH` has system dirs only, root scripts pin `PATH` themselves, `hc` is called by absolute path as `claude`; re-test: planted `jq`/`pgrep`/`sleep`/`id`/`setpriv`/`dig`/`curl` never ran, policy stays DROP.
- Fixed: `from=` removed from `authorized_keys` (userspace tailscaled delivers from 127.0.0.1, so it would never match); sshd `ListenAddress 127.0.0.1`; the tailnet policy is the gate.
- Fixed: `/var/lib/tailscale` 0700; telemetry off (`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`), `sentry.io` and `statsig.anthropic.com` removed from the allowlist.
- To do in compose (4.1): mount only `CLAUDE.md`, `settings.json`, `agents/`, `skills/` from the Mac's `~/.claude`, not the whole directory (it holds transcripts and history of other projects).
- Accepted: `gh auth login` stores the token in `~/.config/gh/hosts.yml` on the home volume; deleting the mounted file does not revoke it (revoke on GitHub, or delete the volume). `TS_AUTHKEY` must be removed from compose after the first join and be a one-use, short-lived key. Allowlisted CDNs (npm, PyPI) and the DNS upstream are residual exfiltration channels.
- Open: whether deny rules apply under bypass mode; `hc server status` auto-starts the core, so it cannot detect a crash.

## Migration Plan

Additive. Spike, build, start with selected repos, join the tailnet, merge the policy PR, add the machine in herdr; switch to all of `~/geek` once `ci-plan-apply` lands. Rollback: `tailscale logout` in the box, `docker compose down`, `docker volume rm claude-box-home claude-box-tailscale claude-box-ssh-hostkeys`, remove the device in the console, revert the policy PR, remove the Mac-side changes listed in the proposal.

## Open Questions

- Does the herdr iPhone app add `claude-box` with the pre-seeded `herdr-mobile` key without trying its first-login key install? (Port is no longer a question: sshd listens on 22.)
- Does `tailscaled` run cleanly as a dedicated non-root user in userspace mode, and does DERP-only (no UDP) keep SSH usable from the phone?
- Does `hc server start` stay in the foreground or daemonize? (Supervisor adapts either way.)
- Managed `CLAUDE.md` path and whether deny rules apply under bypass mode.
