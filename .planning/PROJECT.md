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
| Distributed local env isolation & wiki wiring for v3.0 | Open-source Git-backed Markdown wikis (`llm-wiki` + pure `zensical.toml`, zero MkDocs) in physically separate `work` / `personal` local repos; `dotfiles` manages ONLY local workstation config (`chezmoi` contexts, `wiki-ctx`, `wiki-sync`, OpenCode V2 `mcp.servers`, context-root `.opencode/opencode.jsonc`, and local negative leak audit). | Remote Zensical hosting/SSO (`oauth2-proxy`, Tinyauth, S3/CloudFront), CI/CD pipelines, and multi-writer wiki internals live in the dedicated wiki repos; the dual-runtime (`dimitritholen` `.wiki/` vs `geronimo-iia` MCP) choice is deferred as an open point pending the work wiki ADR. |

## Current Milestone: v3.0 Cross-Project Shared Memory (Local Env Only)

**Goal:** Configure the `chezmoi`-portable local environment for isolated `work` and `personal` wiki workflows (`wiki-ctx`, `dot_gitconfig.tmpl` `includeIf`, local `wiki-sync`, OpenCode V2 `mcp.servers` migration, context-isolated `.opencode/opencode.jsonc`, and negative leak verification), plus v2.0 cleanup closure.

**Target features:**
- **Physical Work / Personal Isolation (Phase 16):** Separate local wiki repos/clones (remote-backed `work` and local-only `personal`), `memory-contexts.json`, fail-closed context router (`wiki-ctx`, handling custom-port SSH Git URLs and macOS `CloudStorage` symlinks), `dot_gitconfig.tmpl` `includeIf` alignment, and `.gitignore`/pre-commit guards so work data never mixes with personal data or public `dotfiles` git.
- **Local Wiki Hydration, OpenCode V2 & Context Wiring (Phase 17):** Local `wiki-sync` hydration (supporting remote-backed `work` repos and local-only `personal` repos without a remote yet), migration of `run_onchange_setup-opencode.sh.tmpl` to OpenCode V2 `mcp.servers.<name>` (unblocking Milestone v4.0 `365-bridge`), context-root `.opencode/opencode.jsonc` (`pool: false`), and local personal wiki runtime wiring (deferred open point pending work wiki ADR).
- **Local Verification, Negative Leak Audit & Dotfiles Docs (Phase 18):** Automated negative leak checks across `work` and `personal` local contexts, `chezmoi apply` idempotency, `<120ms` Zsh startup check, cross-OS package parity (`zensical` + `rumdl`), and `README.md`/`docs/` updates for local setup.
- **v2.0 Cleanup (Phase 14, complete):** Narrow `OFFICECLI_SKIP_UPDATE` to Linux-only and reconcile `REQUIREMENTS.md` validation/traceability state.

> **Out of `dotfiles` planning:** Remote Zensical hosting/SSO (`oauth2-proxy`, Entra ID, Tinyauth, AWS S3/CloudFront), CI/CD pipelines, and multi-writer wiki internals belong in the respective dedicated wiki repositories, not `dotfiles`. The dual-runtime choice (`dimitritholen` Python `.wiki/` vs `geronimo-iia` Rust MCP) is deferred as an open point pending the work wiki ADR.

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

## Planned Milestones

### v4.0 — M365 Copilot Proxy Integration (`365-bridge`)
**Source blueprint:** `../365-bridge/DOTFILES-INTEGRATION.md` (local MVP sibling repo `365-bridge/m365-copilot-proxy`)
**Goal:** Integrate `cramt/m365-copilot-proxy` into the `chezmoi` stack (`LaunchAgent` / `systemd` user service on `127.0.0.1:4141`, LiteLLM `:4000` routing, OpenCode `m365-*` models, and anti-`Disengaged` tool-budget/profile isolation) after `v3.0` completes OpenCode V2 migration.

---
### v5.0 — Windows Native Toolchain
**Goal:** Reproduce the verified Windows setup from a clean host, including PowerShell, package installation, OpenCode and GSD. Prefer OpenCode Desktop on Windows and support switching to the TUI without losing project context. Close the outstanding Windows acceptance test with recorded evidence.

### v6.0 — Unified Desktop UI
**Goal:** Deliver an opt-in, reversible Catppuccin Mocha desktop across Windows, CachyOS KDE Plasma and macOS using maintained projects and native controls. Start with the [desktop study](../docs/desktop/README.md).

*Last updated: 2026-12-18*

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
