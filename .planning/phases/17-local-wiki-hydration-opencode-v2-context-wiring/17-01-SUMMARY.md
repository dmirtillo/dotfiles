---
phase: 17-local-wiki-hydration-opencode-v2-context-wiring
plan: 01
subsystem: infra
tags: [wiki-sync, python, git, zensical, local-hydration]

requires:
  - phase: 16-chezmoi-contexts-physical-isolation-router
    provides: ~/.config/opencode/memory-contexts.json and wiki-ctx contract
provides:
  - On-demand ~/.local/bin/wiki-sync CLI (dot_local/bin/executable_wiki-sync)
  - Automated unit and integration test suite in tests/test_wiki_sync.py
affects: [18-local-verification, local-wiki-hydration]

tech-stack:
  added: []
  patterns:
    - "On-demand explicit CLI hydration (zero Zsh startup impact)"
    - "Safe remote pull --rebase with dirty-tree skip, --autostash, and offline warning exit 0"
    - "Optional zensical build --strict --check when zensical.toml exists without locking LOCAL-02 runtime"

key-files:
  created:
    - dot_local/bin/executable_wiki-sync
    - tests/test_wiki_sync.py
  modified: []

key-decisions:
  - "Keep LOCAL-02 llm-wiki runtime selection (dimitritholen vs geronimo-iia) open/deferred while supporting optional zensical build --strict via --check."
  - "Exit 0 with stderr warning when remote clone/pull fails due to unreachable/offline origin so local offline work is never blocked."

patterns-established:
  - "WIKI_CTX_CONFIG override shared between wiki-ctx and wiki-sync for sandboxed testing."

requirements-completed:
  - LOCAL-01

duration: 8min
completed: 2026-12-16
---

# Phase 17 Plan 01: Local Wiki Hydration CLI (`wiki-sync`) Summary

**Implemented `~/.local/bin/wiki-sync [work|personal|all]` with safe remote `git pull --rebase`, dirty-tree guard/`--autostash`, offline fallback, local-only verification, and optional `--check` (`zensical build --strict`) while leaving `LOCAL-02` `llm-wiki` runtime selection open.**

## Accomplishments
- Created `dot_local/bin/executable_wiki-sync` reading `WIKI_CTX_CONFIG` or `~/.config/opencode/memory-contexts.json`.
- Implemented remote-backed hydration (clone if absent, `git pull --rebase` when clean, skip with warning on uncommitted edits unless `--autostash`, warn & exit `0` when offline/unreachable, fail non-zero on rebase conflict or non-empty non-git target).
- Implemented local-only verification (`wiki_url == ""`) checking directory existence and readability without calling remote git, plus `--check` running `zensical build --strict -f <wiki_dir>/zensical.toml` when present.
- Created `tests/test_wiki_sync.py` (6 integration/unit test cases) and verified all 18 tests across `tests/test_wiki_sync.py` and `tests/test_wiki_ctx.py` pass.

## Verification
- `python3 -m unittest tests/test_wiki_sync.py tests/test_wiki_ctx.py` — 18/18 passed.
- `chezmoi apply` deployed `~/.local/bin/wiki-sync`; live `~/.local/bin/wiki-sync all` skips unconfigured wiki directories cleanly (exit 0).
