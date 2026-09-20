# Spec delta authoring guide

Deltas live at `openspec/changes/<id>/specs/<capability>/spec.md`, one folder per capability.

## Structure
```markdown
## ADDED Requirements
### Requirement: Channel sources can be refreshed on a schedule
The system SHALL refresh each configured source at its configured interval.

#### Scenario: Scheduled refresh succeeds
- **WHEN** a source's interval elapses
- **THEN** the source is fetched and its channels are updated
```

## Rules
- Section headers: `## ADDED Requirements`, `## MODIFIED Requirements`, `## REMOVED Requirements`, optionally `## RENAMED Requirements`.
- Requirement header is exactly `### Requirement: <name>`; body uses normative SHALL/MUST.
- Every requirement needs at least one scenario, header EXACTLY `#### Scenario: <name>` (four hashes; not bullets, bold, or three hashes). Missing or malformed scenarios are the most common `--strict` failure.
- Scenario steps use `- **WHEN** ...` / `- **THEN** ...` (`AND` optional).
- MODIFIED: copy the FULL existing requirement from `openspec/specs/<cap>/spec.md` (header text must match exactly), then edit. A partial paste drops detail on archive.
- REMOVED: include the requirement header plus a `**Reason**` (and migration note if any).
- ADDED must not duplicate an existing requirement name; use MODIFIED instead.
- Find existing text: `rg -n "### Requirement:" openspec/specs/<cap>`.
- Inspect parsed deltas when validation fails: `openspec show <id> --json --deltas-only`.
