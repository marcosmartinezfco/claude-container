# claude-box Specification

## Purpose
TBD - created by archiving change claude-box. Update Purpose after archive.
## Requirements
### Requirement: Container image
The repository SHALL define `claude-box` under `.devcontainer/` as a dev container backed by a `compose.yaml`, built from a Debian base pinned by digest. The image SHALL include Claude Code (pinned, auto-update disabled), OpenSpec, uv, fish, gh, git, herdr-core and Tailscale, and SHALL run the workload as a non-root user named like the Mac user. It MUST NOT contain sudo or files with setuid/setgid bits.

#### Scenario: Tools available
- **WHEN** a shell is opened in a freshly built box
- **THEN** `claude`, `openspec`, `uv`, `fish`, `gh`, `git`, `hc` and `tailscale` all run

#### Scenario: No privilege escalation helpers
- **WHEN** `find / -xdev -perm /6000 -type f` and `which sudo` run in the box
- **THEN** both return nothing

### Requirement: Hardened runtime
The box SHALL run with all Linux capabilities dropped for every long-running process, no-new-privileges set, a read-only root filesystem with tmpfs for `/tmp`, `/run`, `/run/sshd` and `/var/tmp`, and limits on processes, memory and CPU. It MUST NOT run privileged, share host namespaces, or mount the Docker socket.

#### Scenario: No effective capabilities
- **WHEN** `grep CapEff /proc/self/status` runs in an SSH session in the box
- **THEN** the value is all zeros

#### Scenario: Read-only root
- **WHEN** a process writes to `/usr` or `/etc`
- **THEN** the write fails with "Read-only file system"

#### Scenario: No Docker socket
- **WHEN** a process looks for `/var/run/docker.sock`
- **THEN** it does not exist

### Requirement: Egress policy
Outbound traffic SHALL be rejected by default for IPv4 and IPv6, except TCP 80 and 443 to public addresses and DNS to Docker's resolvers (127.0.0.11 and the upstream listed in `/etc/resolv.conf`, port 53 only). The Docker host and gateway (`host.docker.internal`), 192.168.65.0/24, all RFC1918 ranges (including the home LAN), link-local, the Tailscale CGNAT range, multicast and reserved ranges MUST be rejected before anything is allowed. Firewall setup SHALL run as root at start with network capabilities that are dropped before any other process starts, and SHALL stop the box if it fails.

#### Scenario: Public web allowed
- **WHEN** a process fetches `https://api.anthropic.com` or any public site over HTTP/HTTPS
- **THEN** the request succeeds

#### Scenario: Mac, LAN and tailnet blocked
- **WHEN** a process connects to `host.docker.internal:27124`, the LAN address 192.168.50.1, or the Mac's tailnet address
- **THEN** the connection fails

#### Scenario: Other ports blocked
- **WHEN** a process connects to a public host on a port other than 80 or 443 (e.g. `github.com:22`)
- **THEN** the connection fails

#### Scenario: Firewall failure
- **WHEN** the firewall rules cannot be applied at start
- **THEN** the box exits instead of running without them

### Requirement: Default-deny egress
Outbound traffic SHALL be dropped by default for IPv4 and IPv6, except to an allowlist (Anthropic, GitHub, npm, PyPI, Tailscale control and DERP, DNS to the resolver). The Docker host gateway, `host.docker.internal` and all RFC1918 ranges, including the home LAN, MUST be blocked. Firewall setup SHALL run as root at start with network capabilities that are dropped before any other process starts, SHALL refresh resolved addresses periodically, and SHALL stop the box if it fails.

#### Scenario: Allowed destination
- **WHEN** Claude calls the Anthropic API from the box
- **THEN** the request succeeds

#### Scenario: Mac and LAN blocked
- **WHEN** a process connects to `host.docker.internal:27124` or to the Mac's LAN address on port 22
- **THEN** the connection fails

#### Scenario: Arbitrary site blocked
- **WHEN** a process fetches a domain not on the allowlist
- **THEN** the connection fails

#### Scenario: Firewall failure
- **WHEN** the firewall rules cannot be applied at start
- **THEN** the box exits instead of running without them

### Requirement: Mac filesystem exposure
The box SHALL see only these Mac paths: `~/geek` and `~/wiki` (read-write, at their Mac absolute paths) and the global Claude config directory (read-only, at a staging path linked into the box user's `~/.claude`). It MUST NOT mount `$HOME`. The `~/geek` mount MUST NOT be enabled until no `.env` or `*.tfvars` secrets remain under `~/geek`.

#### Scenario: Write outside the mounts
- **WHEN** a process in the box creates files outside the mounted paths
- **THEN** nothing changes on the Mac

#### Scenario: Read-only global config
- **WHEN** a process in the box writes to the global `settings.json` or a global skill
- **THEN** the write fails

#### Scenario: Same paths as the Mac
- **WHEN** Claude starts in `~/geek/<repo>` inside the box
- **THEN** the repo's own `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` and `.claude/settings.json` are loaded

#### Scenario: No secret files
- **WHEN** `find ~/geek -name '.env' -o -name '*.tfvars'` runs in the box
- **THEN** it finds nothing

### Requirement: No code planted for the Mac
Paths that the Mac or its tools execute SHALL be read-only in the box: `.git/hooks`, `.git/config`, `.claude`, `.vscode`, `.envrc`, `.pre-commit-config.yaml` and `.devcontainer` in every mounted repo, and `~/wiki/.obsidian`.

#### Scenario: Git hook
- **WHEN** a process in the box writes to `~/geek/<repo>/.git/hooks/pre-commit`
- **THEN** the write fails

#### Scenario: Box config
- **WHEN** a process in the box edits this repo's `.devcontainer/compose.yaml`
- **THEN** the write fails

#### Scenario: Obsidian plugins
- **WHEN** a process in the box writes under `~/wiki/.obsidian/plugins/`
- **THEN** the write fails, while editing a note under `~/wiki` succeeds

### Requirement: GitHub access through a scoped token file
The box SHALL authenticate to GitHub with a fine-grained token covering all of the owner's repositories, with Contents and Pull requests read/write and without Workflows or administration permissions. Agents MAY push branches and open pull requests on any repo and MUST NOT push to `main` or merge (an AGENTS.md rule, not enforced by GitHub Free). The token SHALL be a file mounted read-only at `/run/secrets/gh_token` and loaded with `gh auth login --with-token` at start. It MUST NOT be passed as an environment variable. The box MUST NOT hold cloud (AWS) credentials.

#### Scenario: Push to an allowed repo
- **WHEN** Claude pushes a branch to an allowed repo
- **THEN** the push succeeds

#### Scenario: Workflow files refused
- **WHEN** Claude pushes a commit that changes a file under `.github/workflows/` in any repo
- **THEN** GitHub refuses it (the token has no Workflows permission)

#### Scenario: Token not in the environment
- **WHEN** `env` runs in the box or `docker inspect claude-box` runs on the Mac
- **THEN** the token does not appear

#### Scenario: No cloud credentials
- **WHEN** a process in the box looks for AWS credentials
- **THEN** none are present

### Requirement: Persistent box state
The box's home (gh login, sessions, herdr-core binary and state), the Tailscale state and the sshd host keys SHALL live in named volumes with fixed names that survive rebuilds. Claude Code SHALL authenticate with a long-lived token from `claude setup-token`, kept on the Mac in `~/.config/claude-box/claude_token` and loaded by every shell, so no login is stored in the box.

#### Scenario: Rebuild keeps state
- **WHEN** the box is rebuilt and started again
- **THEN** the box is still on the tailnet, SSH clients see the same host key, and Claude authenticates from the token file

#### Scenario: Fresh volumes
- **WHEN** the box is recreated with its home volume deleted
- **THEN** Claude still authenticates from the token file without a login

### Requirement: Unattended permissions with fixed guardrails
Claude in the box SHALL run with permission prompts skipped. Guardrails SHALL live only in a root-owned `/etc/claude-code/managed-settings.json` that user and project settings cannot override. Bash deny rules are advisory; enforcement that matters is server-side (token scope) and in the container.

#### Scenario: No prompts
- **WHEN** Claude runs a shell command in the box
- **THEN** it does not ask for permission

#### Scenario: Guardrail holds against repo settings
- **WHEN** a repo's `.claude/settings.json` allows `git push --force`
- **THEN** Claude in the box is still denied

### Requirement: Box-only instructions
The box SHALL load an addendum to the global instructions stating that the Obsidian MCP is unavailable (wiki via files and git), that sops, AWS and Kubernetes are unavailable, that interactive forms must not be used, and which repos may be pushed.

#### Scenario: Unattended run
- **WHEN** Claude in the box needs a decision it would normally ask with a form
- **THEN** it records the question in its output instead of blocking

### Requirement: Mac setup unchanged
Building and running the box MUST NOT modify the Mac's `~/.claude`, the gist sync, or the Mac's herdr-core.

#### Scenario: Mac Claude after setup
- **WHEN** the box is running and Claude is started natively on the Mac
- **THEN** it behaves exactly as before the box existed

