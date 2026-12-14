---
phase: 14-v2-0-hygiene-requirements-reconciliation
plan: 01
subsystem: shell-config
tags: [zsh, powershell, chezmoi, officecli, planning]
requires: []
provides:
  - Linux-only OFFICECLI_SKIP_UPDATE scope in Zsh and PowerShell
  - Clean PowerShell profile (removed stray </parameter> tag)
  - Reconciled v3.0 REQUIREMENTS.md with v1.0-v2.0 items in Validated
affects:
  - dot_zshrc.tmpl
  - private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl
  - private_dot_config/powershell/profile.linux.ps1.tmpl
  - .planning/REQUIREMENTS.md
tech-stack:
  added: []
  patterns:
    - Chezmoi OS template conditional for Linux-only env vars
key-files:
  created:
    - .planning/phases/14-v2-0-hygiene-requirements-reconciliation/14-01-PLAN.md
    - .planning/phases/14-v2-0-hygiene-requirements-reconciliation/14-01-SUMMARY.md
    - .planning/phases/14-v2-0-hygiene-requirements-reconciliation/14-VERIFICATION.md
  modified:
    - dot_zshrc.tmpl
    - private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl
    - private_dot_config/powershell/profile.linux.ps1.tmpl
    - .planning/REQUIREMENTS.md
    - .planning/ROADMAP.md
    - .planning/STATE.md
key-decisions:
  - Kept `export OFFICECLI_SKIP_UPDATE=1` in `run_onchange_hydrate_office.sh.tmpl` so provisioning never swaps the binary mid-run on any OS.
requirements-completed:
  - HYG-05
  - HYG-06
duration: 4m
completed: 2026-12-14
---

# Phase 14 Plan 01: v2.0 Hygiene & Requirements Reconciliation Summary

Narrowed `OFFICECLI_SKIP_UPDATE=1` to Linux-only interactive shells across Zsh and PowerShell while preserving it for provisioning hydration and reconciling v2.0 requirements into `## Validated`.

## Performance

- **Duration:** ~4m
- **Completed:** 2026-12-14
- **Tasks:** 2 / 2
- **Files modified:** 3 dotfiles templates + planning docs

## Accomplishments

- Wrapped `export OFFICECLI_SKIP_UPDATE=1` in `dot_zshrc.tmpl` with `{{ if eq .chezmoi.os "linux" }}...{{ end }}`.
- Removed `$env:OFFICECLI_SKIP_UPDATE = "1"</parameter>` (including the stray XML-like `</parameter>` artifact) from `private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl` and added `$env:OFFICECLI_SKIP_UPDATE = "1"` to `private_dot_config/powershell/profile.linux.ps1.tmpl`.
- Retained `export OFFICECLI_SKIP_UPDATE=1` inside `run_onchange_hydrate_office.sh.tmpl`.
- Verified `.planning/REQUIREMENTS.md` tracks all completed v1.0–v2.0 items (including `BREW-01`, `CORE-01`, `CORE-03`) under `## Validated (v1.0–v2.0)` and only `v3.0` items under `## Active`.
- Applied via `chezmoi apply` and verified Zsh startup remains `82.2 ms` mean (`<120ms` budget).

## Deviations from Plan

- Fixed an accidental stray `</parameter>` string at the end of line 288 in `private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl` while removing the global `OFFICECLI_SKIP_UPDATE` export.

## Self-Check: PASSED

- `chezmoi execute-template` confirms `OFFICECLI_SKIP_UPDATE=1` is omitted on macOS and emitted on Linux.
- `env -u OFFICECLI_SKIP_UPDATE pwsh -NoLogo -Command 'Test-Path env:OFFICECLI_SKIP_UPDATE'` returns `False`.
- `env -u OFFICECLI_SKIP_UPDATE zsh -i -c 'echo ${+OFFICECLI_SKIP_UPDATE}'` returns `0`.
- `hyperfine -N --warmup 3 "zsh -i -c exit"` measured `82.2 ms ± 5.6 ms`.
