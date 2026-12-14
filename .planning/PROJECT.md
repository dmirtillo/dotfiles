# Project Context

## What This Is
A centralized dotfiles repository managed by `chezmoi`, providing a consistent development environment across macOS, Arch Linux/CachyOS, and Windows.

## Constraint: always latest
No version pins for tools in this setup (mise `latest`, `pipx upgrade`, brew). `brewup` upgrades everything; setup scripts must tolerate upstream changes and warn loudly rather than pin.

## Core Value
Zero-friction provisioning of a high-performance (<120ms, currently ~96ms) shell environment and toolchain, maintaining exact tool parity across distinct operating systems without compromising native package management.

## Key Constraints
1. **Performance:** Shell startup time must stay under 120ms (measured ~96ms with hyperfine).
2. **Cross-Platform:** Configurations must leverage chezmoi templates to handle OS differences without runtime overhead.
3. **OSS Focused:** Preference for cross-platform, open-source CLI tools.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Use OS-native package managers | Maintaining `Brewfile` (macOS), `Pacfile` (Arch), and `Chocolatey`/`Winget` (Windows) avoids the complexity of forcing a generic wrapper like `mise` or `nix` across vastly different OS architectures. | Native execution via `run_onchange_install-packages` scripts. |
| Secrets handled via chezmoi data | Eliminates the need for a separate secret manager in the critical path; keeps secrets out of the repo entirely. | Interactive prompts on `chezmoi init`. |
| Documentation parity | Messy documentation leads to configuration drift and forgotten tools. | Every feature/tool addition must include a README/docs update. |

## Current Milestone: v3.0 Cross-Project Shared Memory (Work / Personal)

**Goal:** Design and implement a cross-project shared memory architecture for OpenCode and GSD with strict physical isolation between `work` and `personal` contexts, managed via `chezmoi` dotfiles, and close remaining v2.0 follow-ups.

**Target features:**
- **Architectural Research & Review:** Comparative evaluation of storage, retrieval, sync across macOS/Arch, and native GSD/OpenCode integrations (MemPalace wings, Graphify, MCP/SQLite/Git), producing an ADR before implementation.
- **Physical Work / Personal Isolation:** Separate stores and deterministic project-to-context routing so work data never mixes with personal data on disk or in synced/public repos.
- **GSD & OpenCode Integration:** Automated wiring through `chezmoi` (`opencode.json`, GSD hooks/skills, capture/recall lifecycle, `Brewfile`/`Pacfile` packages).
- **v2.0 Cleanup:** Narrow `OFFICECLI_SKIP_UPDATE` scope if appropriate and reconcile `REQUIREMENTS.md` traceability drift.

## Requirements
See: .planning/REQUIREMENTS.md for full requirements inventory and traceability matrix.

### Validated (v1.0–v2.0)

- DOCS-01, TOOL-01: Documentation update workflow and cross-OS package parity (Phase 1, Complete)
- WIN-02: Windows package management via Chocolatey & Winget (Phase 2, Complete — pending Windows host verification)
- WIN-01: PowerShell profile parity with Zsh workflow (Phase 3 & quick task 261016-pws, Complete)
- DEP-01: Core dependency version alignment (Phase 4, Complete — superseded by always-latest constraint)
- BREW-01: Brewfile sync automation (Phase 5, Complete)
- CORE-01: Core spike knowledge integration (Phase 6, Complete)
- CORE-02: Antigravity CLI BYOK implementation (Phase 7, Complete — superseded by Gemini CLI removal)
- CORE-03: OfficeCLI hybrid markitdown workflow (Phase 8, Complete)
- HYG-01..04: Repo hygiene & spike dedupe (Phase 9, Complete)
- SEC-01..04: Secrets & network hardening (Phase 10, Complete)
- ZSH-01..04: Zsh cleanup & startup budget <120ms (Phase 11, Complete)
- OC-01..05: OpenCode & LiteLLM setup fixes (Phase 12, Complete)
- TOOL-02..03: Tooling scripts & docs (Phase 13, Complete)

### Active (v3.0)

- Pending architectural research & requirement definition in `.planning/REQUIREMENTS.md`.

## Target Users
- Davide Mirtillo (Primary Developer)

## Current State
Milestone v2.0 complete and archived (13 phases). Milestone v3.0 started (2026-12-14) focusing on cross-project shared memory (work/personal) and v2.0 follow-up cleanup.

Open item: Phase 2 (Windows toolchain) remains `human_needed` — verify on a Windows host.

---
*Last updated: 2026-12-14*

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state
