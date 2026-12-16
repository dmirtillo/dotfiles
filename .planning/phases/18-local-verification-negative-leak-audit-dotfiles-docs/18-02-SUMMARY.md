---
phase: 18-local-verification-negative-leak-audit-dotfiles-docs
plan: 02
subsystem: docs
tags: [documentation, readme, installation, features, cheatsheet, troubleshooting]

requires:
  - phase: 18-local-verification-negative-leak-audit-dotfiles-docs
    provides: tests/verify-isolation.sh
provides:
  - Updated README.md and docs/{INSTALLATION,FEATURES,CHEATSHEET,TROUBLESHOOTING}.md for local workstation isolation
affects: [milestone-v3.0-complete]

tech-stack:
  added: []
  patterns:
    - "Local-only workstation documentation strictly excluding private names, URLs, and remote wiki hosting/SSO"

key-files:
  created: []
  modified:
    - README.md
    - docs/INSTALLATION.md
    - docs/FEATURES.md
    - docs/CHEATSHEET.md
    - docs/TROUBLESHOOTING.md

key-decisions:
  - "Document local context prompts, ~/projects/{work,personal}, wiki-ctx, wiki-sync, OpenCode V2 mcp.servers, CloudStorage symlink handling, ~/.gitconfig-local, and tests/verify-isolation.sh concisely across existing modular docs."

patterns-established:
  - "Post-doc edit verification via tests/verify-isolation.sh + pre-commit run --all-files."

requirements-completed:
  - VER-02

duration: 5min
completed: 2026-12-16
---

# Phase 18 Plan 02: Dotfiles Documentation Updates Summary

**Updated `README.md`, `docs/INSTALLATION.md`, `docs/FEATURES.md`, `docs/CHEATSHEET.md`, and `docs/TROUBLESHOOTING.md` for local `work`/`personal` context isolation, OpenCode V2 `mcp.servers`, and `tests/verify-isolation.sh`, with all verification and `pre-commit` gates passing.**

## Accomplishments
- Updated `README.md` with context-isolation summary and `bash tests/verify-isolation.sh` verification entrypoint.
- Updated `docs/INSTALLATION.md` with all context/MCP prompts, `~/projects/{work,personal}` directory split, `~/.gitconfig-local` override note, Arch `Pacfile` `yay` install command, and pre-fill `chezmoi.toml` example.
- Updated `docs/FEATURES.md` with OpenCode V2 `mcp.servers` split (`global`, `work`, `personal`), `wiki-ctx`, `wiki-sync`, `CloudStorage` symlink `OPENCODE_CONFIG` handling, and `git-memory-guard`.
- Updated `docs/CHEATSHEET.md` and `docs/TROUBLESHOOTING.md` with daily commands and troubleshooting for fail-closed `wiki-ctx`, `wiki-sync --autostash`/`--check`, and `CloudStorage` symlinks.

## Verification
- `bash tests/verify-isolation.sh` — 10/10 checks passed (`77.6ms < 120ms` Zsh startup).
- `pre-commit run --all-files` — all hooks passed (including `pre-commit-leak-guard` and `chezmoi-template-check`).
