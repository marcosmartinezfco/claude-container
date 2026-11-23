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

**Compose inside `.devcontainer/`.** `devcontainer.json` uses `dockerComposeFile: compose.yaml` with `overrideCommand: false`, so the image's entrypoint runs. The hardening options are first-class compose keys (`cap_drop`, `cap_add`, `security_opt`, `read_only`, `tmpfs`, `pids_limit`, `mem_limit`, `cpus`, `restart: unless-stopped`, `healthcheck`, named volumes). Started with `devcontainer up` or `docker compose up -d`. No dev container features (they can add capabilities).

**Image.** Debian slim pinned by digest; architecture from `dpkg --print-architecture`; checksums verified for downloaded binaries; no `curl | sh`. Claude Code pinned, `DISABLE_AUTOUPDATER=1`; updates by rebuild. No sudo, root password locked, setuid/setgid bits stripped. A tiny init (`tini`) plus a supervisor script runs sshd, tailscaled and herdr-core and restarts them.

**Privileges.** Container level: `cap_drop: ALL`, then `cap_add` only `NET_ADMIN`, `NET_RAW`, `SETUID`, `SETGID` for the entrypoint. The entrypoint runs as root only to apply the firewall, then starts every process with `setpriv --reuid/--regid --init-groups --bounding-set=-all --inh-caps=-all --no-new-privs`, so no running process holds capabilities. `no-new-privileges` is set on the container. Root filesystem read-only; tmpfs for `/tmp`, `/run`, `/run/sshd`, `/var/tmp`.
- Scope: the workload user has no capabilities, no sudo, no setuid helpers.

**Egress firewall.** Anthropic's reference `init-firewall.sh` pattern: iptables and ip6tables default DROP, an ipset allowlist resolved from domains (Anthropic API, GitHub incl. its meta CIDRs, npm, PyPI, Tailscale control and DERP), DNS only to the resolver, explicit drops for the Docker host gateway, `host.docker.internal` and RFC1918 (incl. 192.168.50.0/24). Re-resolved every few minutes with an atomic `ipset swap`. The entrypoint exits if any rule fails (fail closed).
- Scope: the box reaches only allowlisted hosts; not the Mac (Obsidian on 27124, sshd on the LAN address), not the LAN.

**Mounts.**
- `~/geek` and `~/wiki` read-write at their Mac absolute paths, so per-project config and memory paths match. Both are git repos, so changes are recoverable.
- Read-only nested bind mounts over `.git/hooks`, `.git/config`, `.claude`, `.vscode`, `.envrc`, `.pre-commit-config.yaml`, `.devcontainer` in each repo and over `~/wiki/.obsidian`. Missing paths are created empty on the Mac first, so Docker does not create root-owned ones. Generated per repo by a small script that lists repos under `~/geek`.
- Global Claude config: the Mac's `~/.claude` directory mounted read-only at `/etc/claude-global`, and `CLAUDE.md`, `settings.json`, `agents/`, `skills/` symlinked into the box user's `~/.claude`. Avoids single-file mounts that go stale when the Mac replaces a file by rename.
- Never `$HOME`, never the Docker socket.
- Gate: the `~/geek` mount is added only after `ci-plan-apply` has removed every `.env` and `*.tfvars` secret; until then only selected repos without secrets are mounted.
- Mac side: global `core.hooksPath` outside shared folders, and diffs are reviewed before Mac tooling runs in a repo the box touched (residual risk: Makefiles, package scripts and source code itself).

**GitHub token as a read-only file.** Fine-grained token: selected repos (not `terraform`, not `tailscale`), Contents and Pull requests read/write, no Workflows, no Administration, short expiry. Stored on the Mac at `~/.config/claude-box/gh_token` (0600, outside any repo), mounted at `/run/secrets/gh_token`, loaded once with `gh auth login --with-token`; `gh auth setup-git` for pushes. Not an environment variable: env vars show in `docker inspect`, `/proc/*/environ` and every child process.
- Scope: the agent can read it; it can push branches and open PRs on allowed repos only. Infra repos stay user-push-only, which is the only protection for `main` on GitHub Free.

**Guardrails in managed settings.** `/etc/claude-code/managed-settings.json` (root-owned, read-only filesystem) sets bypass-permissions mode and deny rules; user and project settings cannot override it. Bash deny rules are advisory (pattern matches are easy to bypass); real enforcement is the token scope, the firewall and the read-only overlays. Whether deny rules apply under bypass mode is verified in tasks.

**Box-only instructions.** A managed `CLAUDE.md` addendum (path verified in tasks): no Obsidian MCP, so the wiki is edited as files and committed with git; no sops, AWS or Kubernetes; no interactive forms, write questions into the output; push only to allowed repos.

**Tailscale.** `tailscaled --tun=userspace-networking` as a dedicated non-root user, state in a named volume, socket not accessible to the workload user. Joined once with a one-time, pre-authorized, tagged auth key (`tag:claude-box`) passed on the first start only. Tagged devices are not owned by the user login, so no current or future user-based rule grants them access.
- Policy in the `tailscale` repo: `tagOwners` for `tag:claude-box`; `iphone` and `mac` → `tag:claude-box:2222`; no rule with the tag as source; tests asserting accepts and denies.
- Scope: a stolen node key gives only an identity that can reach nothing.

**SSH.** OpenSSH as the workload user on port 2222 (no root needed, compatible with no capabilities), `UsePAM no`, keys only, `AllowUsers`, no TCP, agent or X11 forwarding, `PermitTunnel no`. `AuthorizedKeysFile /etc/ssh/authorized_keys/%u`, root-owned, copied in at build: the `herdr-mobile` key with `from=` the iPhone's IPv4 and IPv6 tailnet addresses, and the Mac's key. Host keys in their own named volume.

**herdr-core.** The app does not install the core over SSH; the image seeds `hc` into `~/.local/bin` on the home volume if missing, and its state stays in `~/.local/state/herdr-core` on the same volume, so the app may upgrade it and rebuilds do not trigger re-pairing. Pinned to the Mac's generation (0.1.22). Started by the supervisor, independent of SSH sessions; `hc connect` over SSH attaches to it.

**Named volumes.** `claude-box-home`, `claude-box-tailscale`, `claude-box-ssh-hostkeys`, with fixed names so rebuilds reuse them.

## Risks / Trade-offs

- [herdr-core may have no Linux arm64 build] → Go/no-go spike first; without it the herdr design changes.
- [iptables/ipset behaviour in Docker Desktop's VM on arm64] → Spike first; fall back to iptables-legacy.
- [Allowlist IPs rotate (CDNs)] → Periodic re-resolve; GitHub meta CIDRs.
- [herdr app may not support a custom SSH port] → Use `tailscale serve` to expose 22 on the tailnet mapped to 2222 (verify in userspace mode).
- [Deny rules may not apply in bypass mode] → Verify; rely on container and token controls regardless.
- [Read-only `.git/config` blocks `git remote add` in the box] → Accepted; commits, branches and pushes still work.
- [Source code itself can carry malicious changes] → Review diffs before running anything on the Mac.
- [Docker Desktop file sharing is slower on large repos] → Accepted for agent work.
- [Box and Mac edit the same repo at once] → One agent per repo at a time.
- [Mac sleeps or reboots] → `pmset -c sleep 0`; Docker Desktop starts at login; FileVault means the box returns only after login.

## Migration Plan

Additive. Spike, build, start with selected repos, join the tailnet, merge the policy PR, add the machine in herdr; switch to all of `~/geek` once `ci-plan-apply` lands. Rollback: `tailscale logout` in the box, `docker compose down`, `docker volume rm claude-box-home claude-box-tailscale claude-box-ssh-hostkeys`, remove the device in the console, revert the policy PR, remove the Mac-side changes listed in the proposal.

## Open Questions

- Linux arm64 herdr-core build and install method.
- Does the herdr iPhone app accept a custom port, and can it use a pre-seeded key?
- Managed `CLAUDE.md` path and whether deny rules apply under bypass mode.
- Exact list of repos for the GitHub token.
