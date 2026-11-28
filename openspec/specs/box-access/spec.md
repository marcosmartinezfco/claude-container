# box-access Specification

## Purpose
TBD - created by archiving change claude-box. Update Purpose after archive.
## Requirements
### Requirement: Own tagged tailnet device
The box SHALL join the tailnet as a device named `claude-box` tagged `tag:claude-box`, using a one-time pre-authorized auth key supplied only for the first start. `tailscaled` SHALL run as a dedicated non-root user whose socket the workload user cannot use. The Mac MUST NOT publish any port for the box.

#### Scenario: Box on the tailnet
- **WHEN** the box is running
- **THEN** `tailscale status` on the Mac lists `claude-box` with tag `tag:claude-box`

#### Scenario: Nothing published on the Mac
- **WHEN** `docker port claude-box` runs on the Mac
- **THEN** it prints nothing

#### Scenario: Auth key not kept
- **WHEN** the box restarts after the first join
- **THEN** it reconnects from its state volume without an auth key

### Requirement: Access policy as code
Rules for `tag:claude-box` SHALL be added to `policy.hujson` in the `tailscale` repo with tests. Only `iphone` and `mac` SHALL reach the box, only on its SSH port. The box MUST NOT be able to open connections to any tailnet device. Tests SHALL assert both the accepted and the denied directions.

#### Scenario: Phone and Mac reach the box
- **WHEN** the policy tests run
- **THEN** `iphone` and `mac` are accepted on the box's SSH port

#### Scenario: Box is contained
- **WHEN** the policy tests run
- **THEN** `tag:claude-box` is denied to `mac:22` and `iphone:22`

### Requirement: Unprivileged SSH for herdr
The box SHALL run sshd as the workload user on port 22 (non-root, no capabilities) with keys only, no forwarding, and a root-owned authorized keys file outside the home volume holding the `herdr-mobile` key (restricted with `from=` to the iPhone's IPv4 and IPv6 tailnet addresses) and the Mac's key. Host keys SHALL persist across rebuilds.

#### Scenario: Herdr from the phone
- **WHEN** the herdr iPhone app connects to `claude-box`
- **THEN** it can start an agent in the box and see its status

#### Scenario: Password refused
- **WHEN** `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no claude-box` runs
- **THEN** the login is refused

#### Scenario: Box cannot add keys
- **WHEN** the workload user writes to the authorized keys file
- **THEN** the write fails

### Requirement: Agents survive disconnects
herdr-core SHALL run in the box independently of SSH sessions, and agents started through it SHALL keep running when the herdr client disconnects.

#### Scenario: Phone disconnects
- **WHEN** an agent is running in the box and the phone app is closed
- **THEN** the agent keeps running and is still there when the phone reconnects

### Requirement: Comes back after restarts
The box SHALL restart automatically when Docker Desktop starts, and report health through a container health check covering sshd, tailscaled and herdr-core.

#### Scenario: Docker Desktop restart
- **WHEN** Docker Desktop is quit and started again
- **THEN** the box is running and healthy, and `ssh claude-box true` succeeds from the Mac

