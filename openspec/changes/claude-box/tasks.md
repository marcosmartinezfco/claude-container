## 1. Go/no-go spike

- [x] 1.1 Find a Linux arm64 herdr-core build and its install method. Done 2026-11-24: `releases.herdr.dev/core/latest.json` lists `linux-aarch64` for 0.1.22 (generation 1); installed with `releases.herdr.dev/core/install.sh` (`HC_VERSION`, `HC_INSTALL_DIR`, sha256 checked). Running it without systemd and `hc connect` over SSH are checked in 3.3 and 6.4.
- [x] 1.2 Prove the firewall and privilege drop on Docker Desktop arm64 (done 2026-11-24, Docker 29.5.2, trixie-slim; caps NET_ADMIN, NET_RAW, SETUID, SETGID, SETPCAP; results in design.md): iptables, ip6tables and ipset rules apply, then `setpriv` leaves no capabilities. Check: in a throwaway container, `curl https://api.anthropic.com` works, `curl http://host.docker.internal` fails, and `grep CapEff /proc/self/status` is all zeros for the dropped process.
- [x] 1.3 SSH port: moot. A non-root process binds port 22 in a container with `--cap-drop ALL` and no-new-privileges (verified 2026-11-24), so sshd listens on 22 and neither app needs a custom port.

## 2. Prerequisites on the Mac

- [x] 2.1 Install the `devcontainer` CLI. Check: `devcontainer --version` prints a version. Done: 0.91.0 (npm, /opt/homebrew/bin).
- [x] 2.2 Docker Desktop "Start when you sign in" on; file sharing includes `~/geek`, `~/wiki`, `~/.claude`, `~/.config/claude-box`. Check: settings show both. Decided 2026-11-24: not needed, the owner starts Docker Desktop and the box by hand.
- [x] 2.3 `sudo pmset -c sleep 0`. Check: `pmset -g custom` shows `sleep 0` on AC. Already set (checked 2026-11-24).
- [x] 2.4 Create the fine-grained GitHub token (all repositories; Contents + Pull requests; no Workflows/Administration; long or no expiry) at `~/.config/claude-box/gh_token`, mode 0600. Check: `stat -f %Lp ~/.config/claude-box/gh_token` prints 600. Done: fine-grained, expires 2027-11-24, Actions secrets refused.

## 3. Image

- [x] 3.1 Write `.devcontainer/Dockerfile`: Debian slim by digest, workload user named like the Mac user, Claude Code pinned, OpenSpec, uv, fish, gh, git, openssh-server, Tailscale, herdr-core seed, tini; no sudo; strip setuid; arch via `dpkg --print-architecture`; checksums verified. Check: `docker build` succeeds; `find / -xdev -perm /6000 -type f` in the image returns nothing.
- [x] 3.2 Write the firewall script (Anthropic pattern, IPv6 too, allowlist, blocked gateway/RFC1918, periodic refresh, fail closed). Check: `shellcheck` passes.
- [x] 3.3 Write the entrypoint and supervisor: firewall as root, then `setpriv` drop; start tailscaled (own user), sshd on 22 (`sysctls: net.ipv4.ip_unprivileged_port_start: 22`) and herdr-core (`hc server start`) as the workload user; a root refresher re-resolves the allowlist every 10 min; restart on exit; log to stdout. Check: `docker logs claude-box` shows all three started.
- [x] 3.4 Write `managed-settings.json` (bypass mode, deny rules) and the box `CLAUDE.md` addendum; copy to `/etc/claude-code/`. Check: files present and root-owned in the image.
- [x] 3.5 Write sshd config (keys only, no forwarding, `UsePAM no`, `AllowUsers`, root-owned `AuthorizedKeysFile /etc/ssh/authorized_keys/%u`) and `authorized_keys` with the `herdr-mobile` key (`from=` IPv4 + IPv6) and the Mac's key. Check: `sshd -t` passes in the image.

## 4. Container

- [ ] 4.1 Write `.devcontainer/compose.yaml`: `cap_drop: ALL` + minimal `cap_add`, `no-new-privileges`, `read_only` + tmpfs, pids/mem/cpu limits, `restart: unless-stopped`, healthcheck, named volumes `claude-box-home`, `claude-box-tailscale`, `claude-box-ssh-hostkeys`, token file at `/run/secrets/gh_token`, `~/.claude` read-only at `/etc/claude-global`, selected repos only (until 7.1). Check: `docker compose config` is valid and lists no `docker.sock` and no `$HOME` mount.
- [ ] 4.2 Write `.devcontainer/devcontainer.json` (`dockerComposeFile`, `overrideCommand: false`, no features). Check: `devcontainer up` starts `claude-box` and `docker inspect -f '{{.State.Health.Status}}' claude-box` prints `healthy`.
- [ ] 4.3 Write the overlay generator: for each mounted repo, create missing overlay paths on the Mac and emit read-only mounts for `.git/hooks`, `.git/config`, `.claude`, `.vscode`, `.envrc`, `.pre-commit-config.yaml`, `.devcontainer`, plus `~/wiki/.obsidian`. Check: generated compose override lists them all.
- [ ] 4.4 Log Claude in interactively (`docker exec -it claude-box claude`). Check: `claude -p "say ok"` replies in the box.

## 5. Verify isolation

- [ ] 5.1 Capabilities and privileges. Check: over SSH, `CapEff` is all zeros; `which sudo` empty; writing to `/etc` fails.
- [ ] 5.2 Egress. Check: Anthropic API works; `host.docker.internal:27124`, the Mac's LAN IP on 22, 192.168.50.1 and a random domain all fail; IPv6 to a public host fails.
- [ ] 5.3 Mounts. Check: `touch ~/should-not-exist` in the box leaves nothing on the Mac; writing the global `settings.json`, a repo's `.git/hooks/pre-commit`, this repo's `.devcontainer/compose.yaml` and `~/wiki/.obsidian/plugins/x` all fail; editing a wiki note succeeds.
- [ ] 5.4 Token. Check: `env | grep -i gh_` and `docker inspect claude-box` show no token; pushing a branch to a repo works; pushing a change under `.github/workflows/` is refused.
- [ ] 5.5 Guardrails. Check: in a scratch repo whose `.claude/settings.json` allows `git push --force`, Claude in the box is denied; record whether deny rules apply under bypass mode.
- [ ] 5.6 Project config at Mac paths. Check: Claude started in the box in `~/geek/derivada` lists `lesson-builder`.
- [ ] 5.7 Rebuild keeps state. Check: after `devcontainer up --remove-existing-container`, Claude is logged in, Tailscale connected, and the SSH host key fingerprint is unchanged.
- [ ] 5.8 Mac untouched. Check: `git -C ~/.claude/skills status` is clean and Claude on the Mac starts normally.

## 6. Network and herdr

- [ ] 6.1 Create a one-time, pre-authorized auth key tagged `tag:claude-box`; join on first start (`TS_AUTHKEY` from the Mac shell for that start only). Check: `tailscale status` on the Mac lists `claude-box` with the tag; a restart reconnects without the key.
- [ ] 6.2 PR to the `tailscale` repo: `tagOwners`, rules `iphone`/`mac` → `tag:claude-box:22`, tests accepting those and denying `tag:claude-box` → `mac:22`, `iphone:22`. Check: policy test workflow passes; apply on merge.
- [ ] 6.3 After the policy applies: password login refused. Check: `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no claude-box` is refused.
- [ ] 6.4 No ports on the Mac. Check: `docker port claude-box` prints nothing.
- [ ] 6.5 Add `Host claude-box` to the Mac's `~/.ssh/config` and add the machine in herdr on the Mac. Check: a space on `claude-box` starts Claude and shows its status.
- [ ] 6.6 Add `claude-box` in the herdr iPhone app. Check: start an agent from the phone, close the app, reopen: the agent is still running.

## 7. Full workspace

- [ ] 7.1 After `ci-plan-apply` (terraform repo, archived 2026-11-23) removed its secrets and `dbt/.env` (AWS + Nessie, the last secret file in `~/geek`) is moved out of the tree or masked with an empty read-only overlay, switch the mount to all of `~/geek` and regenerate overlays. Check: `find ~/geek -name '.env' -o -name '*.tfvars'` in the box returns nothing.

## 8. Day-2 operations

- [ ] 8.1 Restart behaviour. Check: quit and relaunch Docker Desktop; `docker ps` shows `claude-box` healthy and `ssh claude-box true` works.
- [ ] 8.2 Upgrades by rebuild (bump pinned versions, `devcontainer up --build`). Check: `claude --version` shows the new version after rebuild.
- [ ] 8.3 Disk usage. Check: `docker system df -v` lists the three volumes with sizes.
- [ ] 8.4 Rollback rehearsal on paper: `tailscale logout`, `docker compose down`, `docker volume rm claude-box-home claude-box-tailscale claude-box-ssh-hostkeys`, remove device, revert policy PR, remove Mac-side changes. Check: steps listed in the README.

## 9. Document

- [ ] 9.1 Wiki: new `components/claude-box.md`, links from `macbook` and `tailscale`, `index.md`, `log.md`. Check: committed and pushed in `~/wiki`.
- [ ] 9.2 README section in this repo: start, stop, rebuild, rollback. Check: section present.
