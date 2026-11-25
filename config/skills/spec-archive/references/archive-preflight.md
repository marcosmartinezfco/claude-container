# Archive pre-flight checklist

- [ ] Correct change id; not already under `openspec/changes/archive/`
- [ ] Working tree clean or only contains this change's files (`git status`)
- [ ] All `tasks.md` items `- [x]` (`openspec instructions apply --change <id> --json` -> `progress`)
- [ ] `openspec validate <id> --strict` clean, zero warnings
- [ ] Each delta matches what shipped: ADDED (new behavior exists), MODIFIED (full requirement text current), REMOVED (behavior really gone)
- [ ] Implementation PR merged (or user confirms it will be) so specs and code land together
- [ ] No `-y/--yes`, `--skip-specs`, `--no-validate` anywhere in the command
- [ ] Non-TTY procedure: dry run `openspec archive <id> </dev/null` to capture the prompt; AskUserQuestion; then `printf 'y\n' | openspec archive <id>` (one delayed `y` per approved prompt, `(printf 'y\n'; sleep 1; printf 'y\n') | ...`). This answers the prompt after approval; it is not `--yes`.
- [ ] After archive: `openspec/specs/<cap>/spec.md` updated, `openspec/changes/archive/YYYY-MM-DD-<id>/` present
- [ ] `openspec validate --specs --strict` clean
- [ ] Commit `archive(<id>): completed` (+ attribution trailer, pre-commit run)
- [ ] `git fetch origin && git diff origin/main -- openspec/specs` is empty once merged; otherwise the archive is stranded, needs a PR

## Failure notes
- Archive aborts on a MODIFIED requirement not found: the header text in the delta must match `openspec/specs` exactly; fix the delta, re-validate, retry.
- Bare `openspec archive <id>` from the Bash tool fails with "User force closed the prompt" and changes nothing; that is expected, use the procedure above.
- Do not "fix" a warning by adding `--skip-specs`; tooling-only changes should be reported to the user, who decides.
