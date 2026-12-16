---
phase: 16-chezmoi-contexts-physical-isolation-router
plan: 03
subsystem: infra
tags: [git, pre-commit, chezmoi, isolation, anti-leak, security]

requires:
  - phase: 16-chezmoi-contexts-physical-isolation-router
    provides: chezmoi context prompts, 0600 memory-contexts.json, git includeIf rules, and wiki-ctx CLI (16-01, 16-02)
provides:
  - Hardened .gitignore and pre-commit anti-leak guard in dotfiles (ISO-04)
  - Fixed chezmoi-template-check in .pre-commit-config.yaml (--init --stdinisatty=false + .planning/ exclusion) (ISO-04)
  - Opt-in per-repo ~/.local/bin/git-memory-guard installer and checker without global core.hooksPath (ISO-04)
  - Sandbox isolation test suite tests/test_git_isolation.sh (ISO-02, ISO-04)
  - Consolidated ~/projects/work/ and ~/projects/personal/ workstation layout + updated ~/.local/share/chezmoi symlink (ISO-02)
affects: [17-local-wiki-hydration, 18-local-verification]

tech-stack:
  added: []
  patterns:
    - "tomllib-driven pre-commit leak guard checking staged diffs against local ~/.config/chezmoi/chezmoi.toml private values"
    - "Opt-in per-repo .git/hooks/pre-commit installer (# git-memory-guard-managed) preserving third-party hooks"
    - "Canonical realpath symlink preservation during ~/projects/{work,personal} consolidation"

key-files:
  created:
    - scripts/pre-commit-leak-guard.sh
    - dot_local/bin/executable_git-memory-guard
    - tests/test_git_isolation.sh
  modified:
    - .gitignore
    - .pre-commit-config.yaml

key-decisions:
  - "Excluded ^\\.planning/ from chezmoi-template-check so historical spike draft templates do not break pre-commit run --all-files"
  - "Resolved macOS /var/folders -> /private/var/folders canonical paths via pwd -P inside tests/test_git_isolation.sh for deterministic includeIf matching"

patterns-established:
  - "CHEZMOI_TOML_PATH env override enables deterministic anti-leak testing without reading live workstation secrets"

requirements-completed: [ISO-02, ISO-04]

coverage:
  - id: D1
    description: "Repo .gitignore and pre-commit-leak-guard.sh block memory/wiki artifacts and private chezmoi.toml strings"
    requirement: ISO-04
    verification:
      - kind: integration
        ref: "bash tests/test_git_isolation.sh && pre-commit run --all-files"
        status: pass
    human_judgment: false
  - id: D2
    description: "Opt-in git-memory-guard installs per-repo hook without modifying global core.hooksPath or clobbering third-party hooks"
    requirement: ISO-04
    verification:
      - kind: integration
        ref: "bash tests/test_git_isolation.sh && git config --global core.hooksPath (UNSET)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Workstation ~/projects/{work,personal} consolidation, CloudStorage tasks symlink preservation, 0600 memory-contexts.json, and Git includeIf identity routing"
    requirement: ISO-02
    verification:
      - kind: integration
        ref: "chezmoi apply && chezmoi diff (empty), stat 600, wiki-ctx live checks, 24/24 work repos work_email match, hyperfine zsh 77.3ms"
        status: pass
    human_judgment: false

duration: 18min
completed: 2026-12-16
status: complete
---

# Phase 16 Plan 03: Anti-Leak Guards, Git Isolation Tests & Workstation Consolidation Summary

**Hardened `dotfiles/.gitignore`, wired `scripts/pre-commit-leak-guard.sh` + fixed `chezmoi-template-check` in `.pre-commit-config.yaml`, deployed opt-in `~/.local/bin/git-memory-guard`, consolidated `~/projects/` into `work/` and `personal/`, and verified live `chezmoi apply` + `0600` context contract + `77.3 ms` Zsh startup.**

## Performance

- **Duration:** 18 min
- **Started:** 2026-12-16T12:25:00Z
- **Completed:** 2026-12-16T12:43:00Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments
- Updated `.gitignore` and created `scripts/pre-commit-leak-guard.sh` to block memory/wiki artifacts and dynamic private `chezmoi.toml` values (while still allowing `private_memory-contexts.json.tmpl`).
- Fixed `.pre-commit-config.yaml` (`chezmoi execute-template --init --stdinisatty=false` for `.chezmoi.toml.tmpl`, `exclude: ^\.planning/`, and `pre-commit-leak-guard`) and installed `.git/hooks/pre-commit`.
- Created `dot_local/bin/executable_git-memory-guard` supporting `--install [--force]` and `--check` without touching global `core.hooksPath`.
- Built and passed `tests/test_git_isolation.sh` covering `includeIf` symlink/custom-port routing, global ignore wiki safety, `git-memory-guard`, and `pre-commit-leak-guard.sh`.
- Consolidated `~/projects/` into `~/projects/work/` (preserving the `tasks` `CloudStorage` symlink intact) and `~/projects/personal/`, updated `~/.local/share/chezmoi` to `$HOME/projects/personal/software/dotfiles`, added missing `work_project_dirs`/`personal_project_dirs` keys to `~/.config/chezmoi/chezmoi.toml`, and applied cleanly via `chezmoi apply`.

## Task Commits

1. **Tasks 1–2: Anti-leak pre-commit guards, git-memory-guard, and sandbox tests** - `5585a31`
2. **Task 3 fix: Exclude .planning from chezmoi-template-check & normalize pre-commit formatting** - `188dd65`, `868c351`

## Files Created/Modified
- `.gitignore` - Blocks wiki clones, `.mempalace*`, Tantivy/SQLite indexes, and `memory-contexts.json`
- `scripts/pre-commit-leak-guard.sh` - Staged-diff leak guard reading local `chezmoi.toml` via `tomllib`
- `.pre-commit-config.yaml` - Fixed `chezmoi-template-check` and wired `pre-commit-leak-guard`
- `dot_local/bin/executable_git-memory-guard` - Opt-in per-repo pre-commit guard installer and checker
- `tests/test_git_isolation.sh` - Isolated `$TMPDIR` sandbox test suite for `ISO-02` and `ISO-04`

## Decisions Made
- Added `exclude: ^\.planning/` to `chezmoi-template-check` per plan so historical spike draft templates do not fail `pre-commit run --all-files`.
- Normalized pre-commit trailing whitespace and EOF newlines repo-wide (`868c351`) so `pre-commit run --all-files` exits `0` cleanly.

## Deviations from Plan
- Added a follow-up fix commit (`188dd65`) after `5585a31` omitted `exclude: ^\.planning/` on `chezmoi-template-check`, and committed repo-wide pre-commit whitespace/EOF normalizations (`868c351`) so `pre-commit run --all-files` exits `0`.

## Issues Encountered
- Initial `pre-commit run --all-files` triggered `trailing-whitespace` / `end-of-file-fixer` across pre-existing files and flagged `.planning/spikes/010-chezmoi-officecli-setup/draft_run_onchange_office.sh.tmpl`; resolved via `exclude: ^\.planning/` and committing the formatting pass.

## User Setup Required
None on this workstation (`work_project_dirs` and `personal_project_dirs` were added to `~/.config/chezmoi/chezmoi.toml` without overwriting existing values). Colleagues running `chezmoi init` will be prompted optionally for local context paths.

## Next Phase Readiness
- Phase 16 physical isolation, `memory-contexts.json`, `wiki-ctx`, Git `includeIf`, and anti-leak guards are deployed and verified — ready for Phase 17 (`wiki-sync` and OpenCode V2 context wiring).

---
*Phase: 16-chezmoi-contexts-physical-isolation-router*
*Completed: 2026-12-16*

## Self-Check: PASSED
