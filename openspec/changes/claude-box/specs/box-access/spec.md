## ADDED Requirements

### Requirement: Own tailnet device
The box SHALL join the tailnet as its own device named `claude-box`. The Mac MUST NOT publish any port for it.

#### Scenario: Box on the tailnet
- **WHEN** the box is running
- **THEN** `tailscale status` on the Mac lists `claude-box` with its own tailnet address

#### Scenario: Nothing published on the Mac
- **WHEN** listening ports on the Mac are listed
- **THEN** none belong to the box

### Requirement: Access policy as code
The rules for `claude-box` SHALL be added to `policy.hujson` in the `tailscale` repo, with policy tests. Only `iphone` and `mac` SHALL reach `claude-box`, only on port 22. `claude-box` MUST NOT be able to open connections to any other tailnet device.

#### Scenario: Phone and Mac reach the box
- **WHEN** the policy tests run
- **THEN** `iphone` and `mac` are accepted on `claude-box:22`

#### Scenario: Box is contained
- **WHEN** the policy tests run
- **THEN** `claude-box` is denied to `mac:22` and `iphone:22`

### Requirement: SSH login for herdr
The box SHALL accept SSH logins with keys only (no passwords, no root), matching the Mac's hardening, so the herdr app can log in and run `hc connect`.

#### Scenario: Herdr from the phone
- **WHEN** the herdr iPhone app adds `claude-box` and connects
- **THEN** it can start an agent in the box and see its status

#### Scenario: Password refused
- **WHEN** an SSH client tries password authentication to `claude-box`
- **THEN** the login is refused

### Requirement: Agents survive disconnects
Agents started through herdr-core in the box SHALL keep running when the herdr client disconnects.

#### Scenario: Phone disconnects
- **WHEN** an agent is running in the box and the phone app is closed
- **THEN** the agent keeps running and is still there when the phone reconnects
