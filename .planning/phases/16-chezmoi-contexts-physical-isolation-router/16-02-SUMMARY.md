---
phase: 16-chezmoi-contexts-physical-isolation-router
plan: 02
subsystem: infra
tags: [python3, cli, wiki-ctx, isolation, unittest, chezmoiignore]

requires:
  - phase: 14-v2-0-hygiene-requirements-reconciliation
    provides: clean v3.0 requirements baseline
provides:
  - Fail-closed ~/.local/bin/wiki-ctx Python 3 CLI (ISO-03)
  - Comprehensive unittest edge-case suite in tests/test_wiki_ctx.py (ISO-03)
  - .chezmoiignore exclusions for scripts/ and tests/ (ISO-04)
affects: [16-03, 17-local-wiki-hydration, 18-local-verification]

tech-stack:
  added: []
  patterns:
    - "Stdlib-only Python 3 CLI with Path.is_relative_to and shallow non-following os.scandir symlink indexing"
    - "Fail-closed exit codes (1 on unmapped/conflict/empty-wiki-dir, 2 on missing/invalid config)"
    - "Git local remote verification supporting custom-port ssh://, SCP git@host:path, https://, and github.com OSS fork allowance inside work"

key-files:
  created:
    - dot_local/bin/executable_wiki-ctx
    - tests/test_wiki_ctx.py
  modified:
    - .chezmoiignore

key-decisions:
  - "Used git -C <dir> config --local --get-regexp with ancestor lookup for non-existent nested paths so global gitconfig does not interfere"
  - "Indexed directory symlinks only (entry.is_dir(follow_symlinks=True)) up to depth 2 so symlinked files do not leak external directories"

patterns-established:
  - "WIKI_CTX_CONFIG env override enables isolated sandbox testing without touching ~/.config/opencode/memory-contexts.json"

requirements-completed: [ISO-03, ISO-04]

coverage:
  - id: D1
    description: "Fail-closed Python 3 wiki-ctx CLI resolving canonical paths, shallow symlinks, wiki_dir, and git remotes"
    requirement: ISO-03
    verification:
      - kind: unit
        ref: "python3 -B -m unittest tests/test_wiki_ctx.py -v (12 tests)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Exclude repo-only tests/ and scripts/ directories from home deployment in .chezmoiignore"
    requirement: ISO-04
    verification:
      - kind: unit
        ref: "grep checks and chezmoi execute-template < .chezmoiignore"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-16
status: complete
---

# Phase 16 Plan 02: Fail-Closed Context Router (`wiki-ctx`) Summary

**Stdlib-only Python 3 `wiki-ctx` router CLI with dynamic symlink indexing, Git remote cross-checking, `github.com` OSS fork exception, and 12 passing `unittest` edge cases.**

## Performance

- **Duration:** 4 min
- **Started:** 2026-12-16T11:15:00Z
- **Completed:** 2026-12-16T11:19:00Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- Implemented `dot_local/bin/executable_wiki-ctx` with 14 typed Python 3 functions covering config loading (`WIKI_CTX_CONFIG`), dynamic depth-2 non-following symlink scanning, `Path.is_relative_to` specificity ranking, Git remote parsing (`ssh://` custom port, SCP `git@host:`, `https://`), fail-closed conflict/unmapped exits, `--json`, and `--wiki-dir`.
- Created `tests/test_wiki_ctx.py` with 12 passing `unittest` cases covering spaces, `CloudStorage`-style symlinks, depth limits, sibling prefix collisions, overlapping roots, invalid configs, OSS fork exceptions, and CLI flags.
- Added `scripts/` and `tests/` exclusions to `.chezmoiignore`.

## Task Commits

Each task was committed atomically by the orchestrator:

1. **Tasks 1-2: wiki-ctx CLI, unittest suite, and .chezmoiignore exclusions** - committed cleanly after Wave 1 verification.

## Files Created/Modified
- `dot_local/bin/executable_wiki-ctx` - Fail-closed Python 3 context router CLI
- `tests/test_wiki_ctx.py` - 12-test `unittest` edge-case suite
- `.chezmoiignore` - Excludes `scripts/` and `tests/` from `$HOME` deployment

## Decisions Made
- Scoped `git config` remote lookup to `--local` with nearest existing parent fallback so global Git config never skews local repo remote validation.
- Restricted shallow symlink indexing to directory symlinks (`entry.is_dir(follow_symlinks=True)`).

## Deviations from Plan

None - plan executed as specified.

## Issues Encountered

None.

## User Setup Required

None.

## Next Phase Readiness
- `wiki-ctx` and `memory-contexts.json.tmpl` integrate cleanly and are ready for Wave 2 (`16-03`) workstation consolidation and `chezmoi apply`.

---
*Phase: 16-chezmoi-contexts-physical-isolation-router*
*Completed: 2026-12-16*

## Self-Check: PASSED
