---
phase: 18-local-verification-negative-leak-audit-dotfiles-docs
plan: 01
subsystem: testing
tags: [verification, negative-leak, isolation, chezmoi, opencode-v2, hyperfine, zensical, rumdl]

requires:
  - phase: 16-chezmoi-contexts-physical-isolation-router
    provides: memory-contexts.json, dot_gitconfig.tmpl routing, wiki-ctx, anti-leak guards
  - phase: 17-local-wiki-hydration-opencode-v2-context-wiring
    provides: wiki-sync, OpenCode V2 mcp.servers, context .opencode/opencode.jsonc, symlink wrapper
provides:
  - Reusable git-tracked verification & negative-leak suite in tests/verify-isolation.sh
affects: [18-02-docs, local-verification]

tech-stack:
  added: []
  patterns:
    - "Isolated $TMPDIR 4-profile colleague simulation + chezmoi apply idempotency check"
    - "Canary isolation audit across wiki-ctx, wiki-sync, and real opencode --standalone debug config"
    - "hyperfine v1/v2 JSON schema compatible Zsh <120ms budget gate"

key-files:
  created:
    - tests/verify-isolation.sh
  modified: []

key-decisions:
  - "Support both hyperfine 1.x (results[0].mean) and hyperfine 2.x (results[0].summary.time_wall_clock.mean) JSON export schemas in tests/verify-isolation.sh."

patterns-established:
  - "Single-command local isolation & idempotency regression suite: bash tests/verify-isolation.sh."

requirements-completed:
  - VER-01

duration: 6min
completed: 2026-12-16
---

# Phase 18 Plan 01: Automated Negative Leak & Isolation Suite Summary

**Delivered `tests/verify-isolation.sh`, a reusable `$TMPDIR`-sandboxed verification suite passing all 10 checks (`VER-01` canary/context/Git/OpenCode V2 isolation + `VER-02` 4-profile colleague simulation, `chezmoi apply` idempotency, `Brewfile`/`Pacfile` parity, public hygiene scan, and `76.8ms` Zsh startup).**

## Accomplishments
- Created `tests/verify-isolation.sh` covering:
  - 4-profile fresh-colleague simulation (`empty`, `personal_only`, `work_only`, `full`) with isolated `chezmoi apply` + second-run `chezmoi diff` idempotency checks and `.chezmoi.toml.tmpl` init rendering.
  - `WORK_CANARY` / `PERSONAL_CANARY` negative leak verification across `wiki-sync`, `wiki-ctx`, and OpenCode V2 configs (including live `opencode --standalone --print-logs --log-level warn debug config` on `work`, `personal`, and symlinked `CloudStorage` paths).
  - Fail-closed `wiki-ctx` routing (`CloudStorage` symlinks, `github.com` OSS fork in `work`, remote/path conflicts, unmapped dirs) and Git `includeIf` + `~/.gitconfig-local` + repo-local overrides + global ignore.
  - Public repo hygiene scan (`git ls-files` blocked artifact patterns + private token scan against local `chezmoi.toml` when present) and cross-OS `Brewfile`/`Pacfile` parity for unpinned `zensical` and `rumdl`.
  - Zsh `<120ms` startup verification via `hyperfine`.

## Verification
- `bash tests/verify-isolation.sh` — 10/10 checks passed (`76.8ms < 120ms` Zsh startup).
- `python3 -m unittest tests/test_wiki_ctx.py tests/test_wiki_sync.py` — 18/18 tests passed.
- `bash tests/test_git_isolation.sh` — passed.
- `bash tests/test_opencode_v2_contexts.sh` — passed.
- `chezmoi diff` — clean (zero unintended drift).
