## ADDED Requirements

### Requirement: Container image
The repository SHALL define `claude-box` as a dev container under `.devcontainer/`, built from a Debian base and running as a non-root user named like the Mac user. The image SHALL include Claude Code, OpenSpec, uv, fish, gh, sops, git, herdr-core and Tailscale.

#### Scenario: Tools available
- **WHEN** a shell is opened in a freshly built box
- **THEN** `claude`, `openspec`, `uv`, `fish`, `gh`, `sops`, `git`, `hc` and `tailscale` all run

#### Scenario: Non-root user
- **WHEN** `id -un` runs in the box
- **THEN** it prints the Mac username and the user is not root

### Requirement: Mac filesystem exposure
The box SHALL see only these Mac paths: `~/geek` (read-write, mounted at the same absolute path), `~/wiki` (read-write, same path), and the global Claude config files `~/.claude/CLAUDE.md`, `~/.claude/settings.json`, `~/.claude/agents/` and `~/.claude/skills/` (read-only). It MUST NOT mount `$HOME` or the Docker socket.

#### Scenario: GitHub access
- **WHEN** `gh auth status` runs in the box
- **THEN** it is authenticated with a token dedicated to the box, supplied from an uncommitted env file, not the Mac's Keychain token

#### Scenario: No cloud credentials
- **WHEN** a process in the box looks for AWS credentials
- **THEN** none are present

#### Scenario: Write outside the mounts
- **WHEN** a process in the box deletes or creates files outside the mounted paths
- **THEN** nothing changes on the Mac

#### Scenario: Read-only config
- **WHEN** a process in the box tries to modify `~/.claude/settings.json` or a file in `~/.claude/skills/`
- **THEN** the write fails

#### Scenario: Same paths as the Mac
- **WHEN** Claude starts in `~/geek/<repo>` inside the box
- **THEN** the repo's own `CLAUDE.md`, `.claude/agents/`, `.claude/skills/` and `.claude/settings.json` are loaded

#### Scenario: No Docker socket
- **WHEN** a process in the box looks for `/var/run/docker.sock`
- **THEN** it does not exist

### Requirement: Persistent box state
The box's writable Claude state (login, sessions, history) and Tailscale state SHALL live in named volumes that survive rebuilds.

#### Scenario: Rebuild keeps login
- **WHEN** the box is rebuilt and Claude is started again
- **THEN** Claude is still logged in and the box is still on the tailnet

### Requirement: Unattended permissions with fixed guardrails
Claude in the box SHALL run with permission prompts skipped. A managed settings file baked into the image SHALL hold rules that project or user settings cannot override, including denying force-pushes.

#### Scenario: No prompts
- **WHEN** Claude runs a shell command in the box
- **THEN** it does not ask for permission

#### Scenario: Guardrail holds against repo settings
- **WHEN** a repo's `.claude/settings.json` allows `git push --force`
- **THEN** Claude in the box is still denied

### Requirement: Mac setup unchanged
Building and running the box MUST NOT modify files in the Mac's `~/.claude`, the gist sync, or the existing herdr-core on the Mac.

#### Scenario: Mac Claude after setup
- **WHEN** the box is running and Claude is started natively on the Mac
- **THEN** it behaves exactly as before the box existed
