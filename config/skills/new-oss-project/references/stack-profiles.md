# Stack profiles

Pick the profile matching the answer to the language question in step 0. Placeholders `{{...}}` are documented in SKILL.md.

Each profile covers: toolchain check, scaffold (plus fixes needed before the first commit), stack-only config, templates, placeholder values, reference repo and past runs, and gotchas. Keep new profiles in the same shape.

## Swift

- Reference repo: `~/geek/iptv` (wiki `components/iptv-app.md`). Past runs: iptv (2026-07-18), airbar (2026-10-22, menu bar app; abandoned and deleted 2026-10-23).
- Toolchain check: `swift --version`, `xcodebuild -version` (full Xcode or Command Line Tools only? see the SwiftLint gotcha).
- Scaffold: `swift package init --type executable --name {{repo}}`. Then, before the first commit:
  - Set the first line of `Package.swift` to `// swift-tools-version: 6.0`. The tool writes the local toolchain's version (6.4 on Xcode 27.1), and the `macos-latest` runner had 6.3.3, so CI failed with "using Swift tools version 6.4.0 but the installed version is 6.3.3".
  - A lowercase `--name` yields `struct <name>`, which fails SwiftLint `type_name` as an error; rename it to UpperCamelCase (`struct Airbar`).
- Lint/format: copy `.swiftlint.yml` and `.swiftformat` from `~/geek/iptv` (`force_unwrapping`, `force_cast`, `force_try` = error; opt-in `redundant_type_annotation`, `empty_count`, `closure_end_indentation`, `toggle_bool`; `function_body_length` 60, `type_body_length` 300, `file_length` 400, `cyclomatic_complexity` 12, `line_length` 120; SwiftFormat: Swift 6, indent 4, maxwidth 120, wrap before-first).
- Templates: `ci-swift.yml` (runs on `macos-latest`), `pre-commit-swift.yaml`. Pre-commit install: `brew install swiftlint swiftformat pre-commit`.
- Gotchas: in macOS CI, `brew untap aws/tap || true` before `brew install` if the runner's tap breaks installs (already in `ci-swift.yml`). SwiftLint needs full Xcode.app (see `{{local_caveats}}`).
- Placeholders: `{{test_hint}}` = `swift build / swift run walkthrough`; `{{local_check_cmd}}` = `swift build` and `swiftformat --lint .`; `{{ci_steps}}` = `build, lint, format check, test`; `{{setup_commands}}` = `brew install swiftlint swiftformat pre-commit` then `pre-commit install`; `{{tools}}` = `swiftlint`/`swiftformat`; `{{config_files}}` = `.swiftlint.yml` / `.swiftformat`.
- `{{style_rules}}`: no force unwrapping (`!`), force casting (`as!`), or `try!` in non-test code.
- Menu bar apps (airbar, deleted): the style reference was oMLX, a native SwiftUI status-item app; plan the product around `MenuBarExtra`/`NSStatusItem` + popover, Keychain for tokens, Swift Charts for graphs.
- `{{local_caveats}}` (iptv; still worth documenting for contributors, although this Mac now has full Xcode 27.1 and the SwiftLint hook works locally): with only Xcode Command Line Tools (no full Xcode), `swiftlint` crashes with a SourceKit loading error; use `SKIP=swiftlint git commit ...` and rely on CI. `swiftformat` is unaffected.

## Python (uv only, never pip)

- Reference repo: none yet (profile verified 2026-09-21 in a throwaway repo; the first real project becomes the reference).
- Toolchain check: `uv --version`, `uv python list --only-installed`.
- Scaffold: `uv init --package --name {{repo}} .` (run inside the already-created repo dir; without the `.`, uv creates a nested `{{repo}}/` subdirectory; src layout; `--app` for services/scripts, `--lib` for libraries with `py.typed`). Pin `.python-version`, set `requires-python`.
- Dev deps: `uv add --dev ruff pytest pytest-cov mypy pre-commit` (add `pytest-asyncio`, `httpx` etc. by framework). Commit `uv.lock`, never hand-edit it.
- Config: merge `templates/pyproject-fragment.toml` into `pyproject.toml`. Ruff rules include T20 (no `print`), E722 (no bare except), S101 (no `assert`) with a per-file ignore for `tests/`.
- Dry run (2026-09-20, throwaway dir, deleted): `uv init --package demo` + dev deps + the fragment gave ruff format/mypy/pytest green and `uv sync --locked --all-groups` OK, but `ruff check` flagged the scaffold's own `print` in `src/demo/__init__.py` (T201). Replace it with real logic or `sys.stdout.write` in the first commit. `pre-commit run` was not exercised on staged files.
- Seed `tests/` with one passing test so CI's test step is real from day one.
- Stack-only config: merge `templates/pyproject-fragment.toml` (see Config above).
- Templates: `ci-python.yml` (`ubuntu-latest`, `uv sync --locked --all-groups` fails CI on a stale `uv.lock`), `pre-commit-python.yaml` (ruff check `--fix`, ruff format, `uv-lock` from `astral-sh/uv-pre-commit`).
- Placeholders: `{{test_hint}}` = `uv run pytest`; `{{local_check_cmd}}` = `uv run ruff check . && uv run ruff format --check . && uv run mypy . && uv run pytest`; `{{ci_steps}}` = `lint, format check, type check, test`; `{{setup_commands}}` = `uv sync` then `uv run pre-commit install`; `{{tools}}` = `ruff` and `mypy`; `{{config_files}}` = `pyproject.toml`; `{{local_caveats}}` = empty.
- `{{style_rules}}`: no `print`, bare `except` or `assert` outside tests; type-annotate everything (mypy strict).
- Framework extras: FastAPI: `fastapi[standard]`, `httpx`, app factory + `/health` route + a TestClient test. CLI: `typer` and a `[project.scripts]` entry. Library: PyPI trusted-publishing workflow as a later OpenSpec change.

## Other stacks (TypeScript/Node, Go, Rust, ...)

No profile exists. Propose the ecosystem's standard linter, formatter, type checker and test runner (and the unsafe constructs to make lint errors), confirm with the user (AskUserQuestion), then write a `ci.yml` keeping the job name `build-and-check` and mirror the checks in `.pre-commit-config.yaml`. After the first project, add a profile here in the shape above and save its CI and pre-commit files as `templates/ci-<stack>.yml` / `templates/pre-commit-<stack>.yaml`.
