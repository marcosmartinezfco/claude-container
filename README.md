# claude-container

My Claude Code setup: global skills, and **claude-box**, a hardened container where Claude runs
unattended and I drive it from herdr (phone or Mac) over Tailscale.

```
.
├── config/                 everything that makes a Mac "mine" (one copy, Mac and box)
│   ├── CLAUDE.md, settings.json, agents/, skills/    → ~/.claude/
│   ├── memory/                                       → Claude's memory notes
│   └── dotfiles/  fish/, gitconfig, ssh_config       → ~/.config/fish, ~/.gitconfig, ~/.ssh/config
├── Brewfile                every Homebrew package (`brew bundle dump --force` to refresh)
├── install.sh              links all of the above into place
├── .devcontainer/          claude-box (Dockerfile, compose.yaml, rootfs/)
├── openspec/               specs and changes
└── .claude/                OpenSpec commands for this repo
```

## Config

```mermaid
flowchart LR
  MC[Mac Claude] --> L["~/.claude/* (links)"] --> C["config/ in this repo"]
  BC[Box Claude] --> C
```

One copy of the setup. Edit it on the Mac (through `~/.claude/...` or `config/...`, same file) and
both sides see it at once; back it up with `git commit && git push`. The box mounts `config/`
read-only, so it can never change the Mac's settings. New Mac: see below. Not in the repo: `~/.claude.json` (MCP servers
and their keys), history, sessions, and `config/skills/synced/` (Claude Code's cache of claude.ai
skills).

## Fresh Mac

```sh
xcode-select --install && /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install gh && gh auth login
mkdir -p ~/geek && gh repo clone marcosmartinezfco/claude-container ~/geek/claude-container
cd ~/geek/claude-container && brew bundle && ./install.sh
gh gist view 3330082c4ff6e8873aaa3331fbab580f --raw > ~/.claude.json   # MCP servers + keys
gh repo clone marcosmartinezfco/wiki ~/wiki                            # + the repos you work on
```

Then: Docker Desktop, Tailscale, herdr and Obsidian apps; new SSH key (add its `.pub` to
`.devcontainer/rootfs/etc/ssh/authorized_keys/claude`); update `mac` in the tailnet policy
(pinned by IP); recreate `~/.config/claude-box/` secrets and start the box. Full runbook in the
wiki (`runbooks/fresh-mac.md`).

## claude-box

```mermaid
flowchart LR
  P[iPhone herdr] -- Tailscale SSH --> B
  M[Mac herdr / ssh] -- Tailscale SSH --> B
  subgraph Mac["Mac (Docker Desktop)"]
    B["claude-box<br/>user claude, no privileges"]
    B -- same paths, read-write --> G["~/geek, ~/wiki"]
    B -. blocked .-> H["Mac services, LAN, tailnet"]
  end
  B -- "HTTP/HTTPS only" --> I[Internet]
```

Same repos at the same paths as the Mac terminal, so `claude` on the Mac and in the box are
interchangeable.

### Use

```sh
docker compose -f .devcontainer/compose.yaml up -d --build   # start / update
docker compose -f .devcontainer/compose.yaml down            # stop (keeps state)
docker compose -f .devcontainer/compose.yaml down -v         # stop and wipe state
ssh claude-box                                               # shell in the box
```

### Secrets (on the Mac, `~/.config/claude-box/`, mode 600)

| File | What | Notes |
|---|---|---|
| `gh_token` | fine-grained GitHub token, all your repos, no Workflows (repos on another user's account, e.g. derivada, need a classic `repo` token instead: not adopted, push those from the Mac) | loaded into `gh` at start; SSH GitHub remotes are rewritten to HTTPS |
| `claude_token` | `claude setup-token` | every shell in the box reads it |
| `ts_authkey` | one-use tagged Tailscale key | first join only, delete afterwards |

### State (Docker volumes, survive `down`/`up` and rebuilds)

| Volume | Holds |
|---|---|
| `claude-box-tailscale` | tailnet identity (deleting it needs a new auth key) |
| `claude-box-ssh-hostkeys` | sshd host key |
| `claude-box-home` | `/home/claude`: gh login, herdr-core and its state |

### Security in one table

| Layer | What |
|---|---|
| Privileges | user `claude`, zero capabilities, no-new-privileges, no sudo or setuid, read-only root fs |
| Network | public 80/443 only; Mac, LAN, tailnet, other ports, IPv6 rejected |
| Mac files | `.git/hooks` and `~/wiki/.obsidian` read-only; `dbt/.env` masked |
| Claude | managed settings: bypass mode, deny rules, repo settings can't add hooks or rules |
| GitHub | agents push branches and open PRs, never to `main`, never merge |
| Tailnet | tagged device; only `iphone`/`mac` reach its SSH; it reaches nothing |

New repo in `~/geek`? Add its `.git/hooks` line to `compose.yaml`.
