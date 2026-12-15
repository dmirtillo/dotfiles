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
| Distributed LLM-Wiki + Zensical for v3.0 shared memory | Open-source Git-backed Markdown wikis (`llm-wiki` + pure `zensical.toml`, zero MkDocs) in separate `work`/`personal` repos (optionally mountable as submodules) served via SSO (`oauth2-proxy`/Entra ID or S3/CloudFront + SSO for `work`, Tinyauth forward-auth for `personal`), supporting both OpenCode and GitHub Copilot CLI without custom OAuth MCP gateways or local vector/ONNX bloat. | Locked architecture for v3.0 (Phases 15–19); Zensical `0.1.6` + `dimitritholen/llm-wiki` prototype validated on `work` repo, ADR in Phase 15 to reconcile pure-Python/Markdown vs `geronimo-iia/llm-wiki` MCP. |

## Current Milestone: v3.0 Cross-Project Shared Memory (Work / Personal)

**Goal:** Design and implement a distributed, 100% open-source cross-project shared memory architecture (`LLM-Wiki + Zensical`) for OpenCode, GitHub Copilot CLI, and GSD with strict physical isolation between `work` and `personal` contexts (separate Git repos, optionally mountable as submodules), multi-user team collaboration via SSO (Microsoft 365 Entra ID / cloud static hosting for `work`, Tinyauth for `personal`), portable `chezmoi` setup for colleagues, and v2.0 cleanup closure.

**Target features:**
- **Architectural Decision Record (ADR) & Distributed Wiki Design:** Evaluate `dimitritholen/llm-wiki` (stdlib Python scripts + relative Markdown links + `.agents/skills/`, validated in initial `work` wiki prototype) vs `geronimo-iia/llm-wiki` (MCP/Tantivy) or a hybrid; lock pure **Zensical** (`zensical.toml` at repo root, `theme.font = false` for non-Google Fonts, `use_directory_urls = false`, `awesome-nav`, `llmstxt`, `rumdl` `flavor = "mkdocs"`, zero MkDocs) schema, conflict-safe multi-writer conventions, and SSO deployment architecture before Phase 16–18 rollout.
- **Physical Work / Personal Isolation:** Separate wiki repos/clones (optionally importable as submodules), `memory-contexts.json`, fail-closed context router (handling custom-port SSH Git URLs and macOS `CloudStorage` symlinks), `dot_gitconfig.tmpl` `includeIf` alignment, and `.gitignore`/pre-commit guards so work data never mixes with personal data or public dotfiles git.
- **Portable Chezmoi & Multi-User Wiki Infrastructure:** Parameterize wiki repo/site endpoints via `.chezmoi.toml.tmpl` so colleagues can install the same dotfiles against shared remote wikis; provide Zensical scaffold (`zensical.toml`, light/dark `theme.css`, `.rumdl.toml`, `llm-wiki` kit) + SSO/CI deploy templates (`oauth2-proxy` / `Tinyauth` / credential-gated S3+CloudFront GitLab CI) and safe `wiki-sync` tooling.
- **GSD, OpenCode v2 & Copilot CLI Integration:** Migrate `run_onchange_setup-opencode.sh.tmpl` to V2 `mcp.servers.<name>`, register per-context isolated `llm-wiki` MCPs (`.opencode/opencode.jsonc`, `pool: false`), and standardize `.agents/skills/` + `AGENTS.md` + `.github/copilot-instructions.md` for both OpenCode and GitHub Copilot CLI while keeping Zsh startup `<120ms`.
- **v2.0 Cleanup:** Narrow `OFFICECLI_SKIP_UPDATE` to Linux-only and reconcile `REQUIREMENTS.md` validation/traceability state.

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
