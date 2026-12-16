---
phase: 16-chezmoi-contexts-physical-isolation-router
plan: 01
subsystem: infra
tags: [chezmoi, git, includeIf, isolation, templates]

requires:
  - phase: 14-v2-0-hygiene-requirements-reconciliation
    provides: clean v3.0 requirements baseline and template hygiene
provides:
  - 8 optional context-isolation prompts in .chezmoi.toml.tmpl (ISO-01)
  - 0600 ~/.config/opencode/memory-contexts.json runtime contract template (ISO-02)
  - Dynamic gitdir symlink + custom-port hasconfig includeIf routing and ~/.gitconfig-local include in dot_gitconfig.tmpl (ISO-02)
  - Global ~/.config/git/ignore blocking only local AI memory scratch and index artifacts (ISO-04)
affects: [16-02, 16-03, 17-local-wiki-hydration, 18-local-verification]

tech-stack:
  added: []
  patterns:
    - "4-arg promptStringOnce with empty default so non-TTY chezmoi init yields empty string"
    - "hasKey/get safe lookups distinguishing absent keys from explicit empty disable"
    - "Positional $1 passing via sh -c -- for safe symlink realpath resolution in chezmoi templates"
    - "hasconfig:remote.*.url: globs covering ssh:// custom ports, SCP *@host:*/**, *@host:*, and raw https://"

key-files:
  created:
    - private_dot_config/private_opencode/private_memory-contexts.json.tmpl
    - private_dot_config/git/ignore
  modified:
    - .chezmoi.toml.tmpl
    - dot_gitconfig.tmpl

key-decisions:
  - "Normalized hostname case in memory-contexts.json and dot_gitconfig.tmpl hasconfig rules while preserving org/path case"
  - "Fallback work_project_dirs to ~/projects/work only when work_project_dirs key is absent and work_email is set"

patterns-established:
  - "private_ prefix on private_memory-contexts.json.tmpl enforces 0600 permissions atomically on chezmoi apply"
  - "Global ~/.config/git/ignore excludes memory scratch/index artifacts only, leaving .wiki/ and static/ unblocked"

requirements-completed: [ISO-01, ISO-02, ISO-04]

coverage:
  - id: D1
    description: "8 optional work/personal context prompts in .chezmoi.toml.tmpl using 4-arg promptStringOnce"
    requirement: ISO-01
    verification:
      - kind: integration
        ref: "chezmoi execute-template --init --stdinisatty=false < .chezmoi.toml.tmpl"
        status: pass
    human_judgment: false
  - id: D2
    description: "0600 private_memory-contexts.json.tmpl runtime context contract"
    requirement: ISO-02
    verification:
      - kind: integration
        ref: "chezmoi execute-template < private_dot_config/private_opencode/private_memory-contexts.json.tmpl"
        status: pass
    human_judgment: false
  - id: D3
    description: "Dynamic realpath gitdir, custom-port/SCP/HTTPS hasconfig includeIf, global excludesfile, and ~/.gitconfig-local in dot_gitconfig.tmpl"
    requirement: ISO-02
    verification:
      - kind: integration
        ref: "chezmoi execute-template --override-data ... < dot_gitconfig.tmpl"
        status: pass
    human_judgment: false
  - id: D4
    description: "Lightweight global private_dot_config/git/ignore without blocking .wiki/ or static/"
    requirement: ISO-04
    verification:
      - kind: unit
        ref: "grep check on private_dot_config/git/ignore"
        status: pass
    human_judgment: false

duration: 4min
completed: 2026-12-16
status: complete
---

# Phase 16 Plan 01: Chezmoi Contexts & Git Routing Summary

**Colleague-portable chezmoi context prompts, 0600 `memory-contexts.json` contract, global memory-scratch ignore, and symlink/custom-port Git `includeIf` routing.**

## Performance

- **Duration:** 4 min
- **Started:** 2026-12-16T11:15:00Z
- **Completed:** 2026-12-16T11:19:00Z
- **Tasks:** 3
- **Files modified:** 4

## Accomplishments
- Added 8 optional `work_*` / `personal_*` prompts to `.chezmoi.toml.tmpl` using 4-arg `promptStringOnce` with empty defaults and generic placeholder examples only.
- Created `private_dot_config/private_opencode/private_memory-contexts.json.tmpl` emitting UTF-8 JSON with safe `hasKey`/`get` lookups, `~` expansion, normalized domains, and `enabled` flags.
- Created `private_dot_config/git/ignore` (`core.excludesfile`) blocking local memory caches/indexes while keeping `.wiki/` and `static/` unblocked.
- Upgraded `dot_gitconfig.tmpl` with `excludesfile`, dynamic `gitdir:` rules (including POSIX symlink resolution via `sh -c --`), `hasconfig:remote.*.url:` rules for custom-port SSH/SCP/HTTPS remotes, and `[include] path = ~/.gitconfig-local`.

## Task Commits

Each task was committed atomically by the orchestrator:

1. **Tasks 1-3: Chezmoi prompts, memory-contexts contract, global ignore, and gitconfig routing** - committed cleanly after Wave 1 verification.

## Files Created/Modified
- `.chezmoi.toml.tmpl` - 8 optional context prompts and `[data]` entries
- `private_dot_config/private_opencode/private_memory-contexts.json.tmpl` - `0600` context configuration JSON template
- `private_dot_config/git/ignore` - Global `core.excludesfile` for memory scratch/index artifacts
- `dot_gitconfig.tmpl` - Dynamic `gitdir:`/`hasconfig:` `includeIf` routing, `excludesfile`, and `~/.gitconfig-local`

## Decisions Made
- Normalized hostname case in `memory-contexts.json` and `dot_gitconfig.tmpl` `hasconfig` patterns while preserving org/path case.
- Preserved `private_dot_ssh/config.d/bitbucket.tmpl` untouched per D-08.

## Deviations from Plan

None - plan executed as specified.

## Issues Encountered

None.

## User Setup Required

None - optional context keys default cleanly to `""` and live workstation values are populated in Plan 16-03.

## Next Phase Readiness
- Ready for Plan 16-03 (`pre-commit-leak-guard.sh`, `test_git_isolation.sh`, workstation directory consolidation, and `chezmoi apply`).

---
*Phase: 16-chezmoi-contexts-physical-isolation-router*
*Completed: 2026-12-16*

## Self-Check: PASSED
