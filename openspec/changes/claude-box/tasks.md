## 1. Prerequisites

- [ ] 1.1 Find out whether herdr-core has a Linux build and how it is installed. Check: a documented download or install command for linux/arm64.
- [ ] 1.2 Install the `devcontainer` CLI on the Mac. Check: `devcontainer --version` prints a version.
- [ ] 1.3 Create a fine-grained GitHub token for the box (contents + pull requests on the chosen repos) and store it in `.devcontainer/.env` as `GH_TOKEN`; add `.devcontainer/.env` to `.gitignore`. Check: `git check-ignore .devcontainer/.env` prints the path.

## 2. Image

- [ ] 2.1 Write `.devcontainer/Dockerfile`: Debian slim, non-root user named like the Mac user, Claude Code, OpenSpec, uv, fish, gh, sops, git, openssh-server, Tailscale, herdr-core. Check: `docker build` succeeds and every tool runs with `--version` in the image.
- [ ] 2.2 Write `.devcontainer/managed-settings.json` (bypassPermissions plus deny rules for force-push, push to `main`, `rm -rf /`) and copy it to `/etc/claude-code/` in the image. Check: the file is present in the built image.
- [ ] 2.3 Add hardened sshd config (keys only, no root, `AllowUsers`) and `.devcontainer/authorized_keys` with the `herdr-mobile` key (with `from=`) and the Mac's key. Check: `sshd -t` passes in the image.

## 3. Container

- [ ] 3.1 Write `.devcontainer/devcontainer.json`: home named volume, Tailscale state volume, read-only mounts of `~/.claude/CLAUDE.md`, `settings.json`, `agents/`, `skills/`, read-write `~/geek` and `~/wiki` at their Mac paths, `.env`, git identity, `--restart unless-stopped`. No `$HOME`, no Docker socket. Check: `devcontainer up` starts `claude-box`.
- [ ] 3.2 Write the entrypoint: start sshd, `tailscaled --tun=userspace-networking`, herdr-core; stay running. Check: `docker exec claude-box pgrep -l 'sshd|tailscaled'` shows both.
- [ ] 3.3 Log Claude in inside the box. Check: `claude -p "say ok"` replies in the box.

## 4. Verify isolation

- [ ] 4.1 Writes outside mounts. Check: `touch ~/should-not-exist` in the box leaves nothing in the Mac's home.
- [ ] 4.2 Read-only config. Check: writing to `~/.claude/settings.json` in the box fails with "Read-only file system".
- [ ] 4.3 No Docker socket, no AWS credentials. Check: `ls /var/run/docker.sock ~/.aws` fails in the box.
- [ ] 4.4 Project config loads at Mac paths. Check: Claude started in `/Users/<user>/geek/derivada` in the box lists derivada's agents (`lesson-builder`).
- [ ] 4.5 Guardrails hold. Check: in a scratch repo whose `.claude/settings.json` allows it, Claude in the box is denied `git push --force`.
- [ ] 4.6 No prompts. Check: Claude runs a shell command in the box without asking.
- [ ] 4.7 Rebuild keeps state. Check: after `devcontainer up --remove-existing-container`, Claude is still logged in and Tailscale still connected.
- [ ] 4.8 Mac untouched. Check: `git -C ~/.claude/skills status` is clean and Claude on the Mac starts normally.

## 5. Network and herdr

- [ ] 5.1 Join the tailnet as `claude-box` (`tailscale up --hostname claude-box`). Check: `tailscale status` on the Mac lists `claude-box`.
- [ ] 5.2 Disable key expiry for `claude-box` in `terraform/workspaces/tailscale`. Check: `tofu plan` shows no changes after apply.
- [ ] 5.3 PR to the `tailscale` repo: host `claude-box`, rules `iphone`/`mac` → `claude-box:22`, tests denying `claude-box` → `mac:22`, `iphone:22`. Check: the policy test workflow passes, then apply on merge.
- [ ] 5.4 Check no Mac ports belong to the box. Check: `lsof -iTCP -sTCP:LISTEN` on the Mac shows nothing new.
- [ ] 5.5 Password login refused. Check: `ssh -o PreferredAuthentications=password claude-box` is refused.
- [ ] 5.6 Add `claude-box` as a machine in herdr on the Mac. Check: a space on `claude-box` starts Claude and shows its status.
- [ ] 5.7 Add `claude-box` in the herdr iPhone app. Check: start an agent from the phone, close the app, reopen: the agent is still running.

## 6. Document

- [ ] 6.1 Update the wiki: new `components/claude-box.md`, links from `macbook` and `tailscale`, `index.md`, `log.md`. Check: pages committed and pushed in `~/wiki`.
- [ ] 6.2 Add a short "claude-box" section to this repo's README (start, rebuild, rollback). Check: section present.
