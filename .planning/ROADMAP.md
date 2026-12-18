# Project Roadmap — Milestone v3.0

**Milestone:** v3.0 — Local Environment Isolation, Wiki Hydration & OpenCode V2
**4 active/completed phases (Phases 14, 16, 17, 18)** | **12 requirements mapped** | Phases 14, 16, 17, 18 complete (11/12 complete, `LOCAL-02` deferred to `MEM-FUT-01`)

> **Note:** Phases 1–13 (Milestones v1.0–v2.0) are complete and archived in `.planning/milestones/archived-20261214-phases/`. Remote Zensical hosting/SSO (`oauth2-proxy`, Tinyauth, S3/CloudFront), CI/CD pipelines, and multi-writer wiki internals live in the dedicated wiki repository planning. Dual `llm-wiki` runtime selection (`dimitritholen` vs `geronimo-iia`) is deferred as an open point pending the work wiki ADR.

---

## Overview

| # | Phase | Goal | Requirements | Success Criteria |
|---|-------|------|--------------|------------------|
| 14 | v2.0 Hygiene & Requirements Reconciliation | Close open v2.0 follow-ups (`OFFICECLI_SKIP_UPDATE` scope and `REQUIREMENTS.md` reconciliation). | HYG-05, HYG-06 | 3 |
| 16 | Chezmoi Contexts, Physical Isolation & Router | Parameterize colleague-portable local wiki paths in chezmoi and enforce fail-closed physical work/personal isolation. | ISO-01, ISO-02, ISO-03, ISO-04 | 4 |
| 17 | Local Wiki Hydration, OpenCode V2 & Context Wiring | Migrate `dotfiles` to OpenCode V2 `mcp.servers`, wire local `wiki-sync` (remote + local-only `personal` wiki), and deploy context-isolated `.opencode/opencode.jsonc`. | LOCAL-01, LOCAL-02, OCMEM-01, OCMEM-02 | 4 |
| 18 | Local Verification, Negative Leak Audit & Dotfiles Docs | Prove zero work/personal cross-leakage locally, verify `<120ms` Zsh budget, `chezmoi apply` idempotency, and document local setup. | VER-01, VER-02 | 3 |

---

## Phase Details

### Phase 14: v2.0 Hygiene & Requirements Reconciliation

**Goal:** Close remaining v2.0 audit follow-ups cleanly before implementing v3.0 memory changes.
**Depends on:** Milestone v2.0 (Phase 13)
**Requirements:** HYG-05, HYG-06
**Success criteria:**

1. `OFFICECLI_SKIP_UPDATE=1` is exported only on Linux in `dot_zshrc.tmpl` and `private_dot_config/powershell/profile.linux.ps1.tmpl`, absent from macOS/Windows interactive shells, and still set inside `run_onchange_hydrate_office.sh.tmpl`.
2. `.planning/REQUIREMENTS.md` lists all completed v1.0–v2.0 items under `## Validated` and tracks only `v3.0` requirements under `## Active`.
3. `chezmoi diff` confirms expected cross-OS template output with zero unintended config drift.

**Plans:** 1/1 plans complete

- [x] 14-01-PLAN.md — Narrow OFFICECLI_SKIP_UPDATE to Linux-only and reconcile REQUIREMENTS.md

---

### Phase 16: Chezmoi Contexts, Physical Isolation & Router

**Goal:** Enable any colleague using these `chezmoi` dotfiles to configure their own local `work` and `personal` project/wiki paths locally while guaranteeing fail-closed physical isolation.
**Depends on:** Phase 14
**Requirements:** ISO-01, ISO-02, ISO-03, ISO-04
**Success criteria:**

1. `.chezmoi.toml.tmpl` prompts optionally for `work_wiki_repo`, `personal_wiki_repo`, `work_project_dirs`, `personal_project_dirs`, and `work_git_domains` without storing any private company/client names or remote hosting URLs in git.
2. `chezmoi apply` generates `~/.config/opencode/memory-contexts.json` (`0600`) and fixes `dot_gitconfig.tmpl` `includeIf` matching across flat, custom-port SSH remote, and symlinked macOS `CloudStorage` project roots.
3. `~/.local/bin/wiki-ctx` resolves canonical `realpath` + git remotes (including custom-port SSH Git remotes) deterministically to `work` or `personal`, and exits non-zero (fail-closed) on unmapped or ambiguous directories.
4. `.gitignore` and git pre-commit checks block accidental commits of wiki clones, Tantivy/SQLite indexes, `.mempalace*`, or exported memory artifacts into `dotfiles` or project repos (without breaking tracked metadata inside dedicated wiki repos).

**Plans:** 3/3 plans complete

Plans:
**Wave 1**

- [x] 16-01-PLAN.md — Chezmoi context prompts, 0600 memory-contexts.json, global git ignore, and Git includeIf routing
- [x] 16-02-PLAN.md — Fail-closed wiki-ctx router CLI, unit/edge test suite, and .chezmoiignore exclusions

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 16-03-PLAN.md — Anti-leak pre-commit guards, sandbox git tests, physical project consolidation, and chezmoi apply

---

### Phase 17: Local Wiki Hydration, OpenCode V2 & Context Wiring

**Goal:** Configure local workstation wiki hydration (`wiki-sync`), migrate `dotfiles` to OpenCode V2 `mcp.servers`, and wire per-context `.opencode/opencode.jsonc` isolation without touching remote Zensical hosting/SSO or locking the dual `llm-wiki` runtime prematurely.
**Depends on:** Phase 16
**Requirements:** LOCAL-01, LOCAL-02, OCMEM-01, OCMEM-02
**Success criteria:**

1. `~/.local/bin/wiki-sync` hydrates/updates configured local `work` and `personal` wiki repos (`git pull --rebase` + graceful offline fallback for remote-backed repos; clean validation/no-op for local-only repos without a remote yet).
2. `run_onchange_setup-opencode.sh.tmpl` emits valid OpenCode V2 `mcp.servers.<name>` configuration (removing `delete config.mcp.servers;`, preserving Craft/OfficeCLI/GSD/Coolify servers, and scoping work-only cloud MCPs), unblocking Milestone v4.0 (`365-bridge`).
3. `chezmoi` deploys context-isolated `.opencode/opencode.jsonc` files (`pool: false`) at mapped `work` and `personal` root directories (outside project git repos) pointing strictly to the active context's local wiki, keeping any global wiki MCP disabled in `~/.config/opencode/opencode.json` and preserving `<120ms` Zsh startup.
4. `LOCAL-02` (`personal` local wiki runtime/scaffold wiring) remains explicitly open/deferred until the work wiki ADR locks `dimitritholen` `.wiki/` vs `geronimo-iia/llm-wiki` vs hybrid (`zensical` + `rumdl` are already provisioned unpinned via `Brewfile`/`Pacfile`).

---

### Phase 18: Local Verification, Negative Leak Audit & Dotfiles Docs

**Goal:** Validate local work/personal isolation, OpenCode V2 wiring, cross-OS provisioning, and local setup docs end to end.
**Depends on:** Phase 17
**Requirements:** VER-01, VER-02
**Success criteria:**

1. Automated negative leak tests confirm a `work` canary term is unreachable from `personal` local contexts/OpenCode sessions, a `personal` canary term is unreachable from `work`, and unmapped directories fail closed in `wiki-ctx`.
2. `chezmoi apply` idempotency, fresh-colleague local onboarding simulation, `hyperfine` `<120ms` Zsh startup check, and Linux/macOS package parity (`zensical` + `rumdl`) all pass.
3. `README.md` and `docs/` document local environment configuration (`wiki-ctx`, `wiki-sync`, OpenCode V2, context isolation) cleanly with zero remote hosting/SSO details in `dotfiles`.

**Plans:** 2/2 plans complete

Plans:
**Wave 1**

- [x] 18-01-PLAN.md — Automated negative leak & isolation suite (`tests/verify-isolation.sh`), 4-profile colleague simulation, idempotency, parity, and Zsh `<120ms` check

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 18-02-PLAN.md — Update `README.md` and `docs/*.md` for local context isolation & verification

---

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 14. v2.0 Hygiene & Requirements Reconciliation | 1/1 | Complete | 2026-12-14 |
| 16. Chezmoi Contexts, Physical Isolation & Router | 3/3 | Complete | 2026-12-16 |
| 17. Local Wiki Hydration, OpenCode V2 & Context Wiring | 2/2 | Complete | 2026-12-16 |
| 18. Local Verification, Negative Leak Audit & Dotfiles Docs | 2/2 | Complete | 2026-12-16 |

---

## Planned Milestones

**Execution priority (2026-12-18): Windows v5.0 first, ahead of M365 v4.0.** Keep milestone IDs stable. The v3.0 audit is still pending. Use the Windows baseline for UI v6.0; prototypes are independent.

### Milestone v4.0 — M365 Copilot Proxy Integration (`365-bridge`)

**Status:** Planned, queued behind the Windows priority.
**Source reference:** `../365-bridge/DOTFILES-INTEGRATION.md` (`cramt/m365-copilot-proxy`)
**Depends on:** Milestone v3.0 (plus OpenCode V2 `mcp.servers` migration)

**Proposed Phases:**

1. **Phase 20 — Proxy Provisioning & Service Daemons:** Clone/build `cramt/m365-copilot-proxy` into `~/.local/share/m365-copilot-proxy`, deploy `private_Library/LaunchAgents/com.m365.proxy.plist.tmpl` (macOS) and user `systemd` unit (Linux) bound to `127.0.0.1:4141`, plus 2FA re-auth helper keeping `~/.config/opencode-m365/` outside git.
2. **Phase 21 — LiteLLM & OpenCode Model Wiring:** Add `m365-*` routes (`m365-claude-sonnet-5`, `m365-claude-sonnet-5.5`, `m365-claude-auto`, `m365-claude-opus`, `m365-claude-opus-4.8`, `m365-gpt-6.2-sol`, `m365-gpt-5.5-think-deeper`) to `private_dot_config/private_litellm/config.yaml.tmpl` and zero-cost model entries to `run_onchange_setup-opencode.sh.tmpl`.
3. **Phase 22 — Anti-`Disengaged` Tool Budget & Verification:** Deploy lightweight M365 OpenCode profile/alias (`oc365` with minimal MCPs / `gsd-surface` alignment, optionally pruning unused Office/Craft MCPs), validate live `tool_calls` + throttling settings (`M365_AVOID_THROTTLING=1`), and update `docs/` + `README.md`.

### Milestone v5.0 — Windows Native Toolchain

**Status:** Next priority. Existing Windows installation is the baseline. No dependency on M365.

1. **Phase 23 — Clean install (`WIN-03`):** Reproduce the [Phase 2 acceptance test](milestones/archived-20261214-phases/02-windows-toolchain/02-HUMAN-UAT.md) in a disposable Windows VM. Record elevation, fallback and failure handling.
2. **Phase 24 — PowerShell and runtime parity (`WIN-04`):** Check existing and fresh hosts, PATH changes, mise and tool discovery in new shells.
   - **Phase 24.1 — Cross-platform desktop tools:** Reduce overlapping apps, keep personal connection data outside Git, verify native OpenSSH and Kiri, and offer a guided Neovim trial with a graphical Git editor.
3. **Phase 25 — OpenCode and GSD (`WIN-05`):** Automate native Windows setup, check CLI/MCP and inventory optional skills, wiki, LiteLLM and Office integrations.
   - **Phase 25.1 — Native Desktop/TUI interoperability (`WIN-07`):** Desktop first, TUI optional. Shared project, session and GSD discovery verified on Windows 2.6.3. Use one native service and configuration. Stop at Desktop-only if a workflow requires glue code or duplicate settings.
   - **Phase 25.2 — Shared plugins:** Use a single wiki-context implementation and upstream Ponytail. Keep legacy hooks retired.
   - **Phase 25.3 — Routing:** Deploy wiki-ctx natively on Windows and test unmapped, overlapping and moved sessions.
   - **Phase 25.4 — Shell independence:** Use native discovery for ordinary directories. Keep the Zsh symlink fallback until Unix isolation tests pass without it.
   - **Phase 25.5 — Integrations:** Verified the Windows ECC upstream catalog, OpenCode V2 standard hooks, agents and commands alongside GSD MCP and Ponytail. Keep native permission checks.
   - **Phase 25.6 — Isolation:** Validate Work/Personal permissions and MCP visibility in both clients using disposable profiles before enabling any context-specific integrations.
   - **Phase 25.7 — Acceptance:** Repeat on Windows, macOS and Linux and document client differences.
4. **Phase 26 — Recovery and release (`WIN-06`):** Exercise repeat application, upgrade and rollback. Publish a Windows runbook and record outstanding manual checks.

**Exit:** Evidence for WIN-03 through WIN-07, including a clean-host run, a documented native client choice and preserved local settings.

### Milestone v6.0 — Unified Desktop UI

**Status:** Planned. [Design study](../docs/desktop/README.md) and [prototype todo](todos/pending/2026-12-18-unified-desktop.md) available. Prototyping can start independently; Windows deployment requires a verified recovery path.

1. **Phase 27 — Dark prototypes (`UI-01`):** Compare two dark glass treatments on dual QHD and laptop layouts. Document the selected variant.
2. **Phase 28 — Shared theme (`UI-02`):** Map Mocha colors, spacing and typography to per-host chezmoi templates and application settings.
3. **Phase 29 — Windows desktop (`UI-03`):** Trial YASB, Windhawk, Rainmeter Gadgets, FancyZones and Wallpaper Engine incrementally.
4. **Phase 30 — Plasma and macOS (`UI-04`):** Reproduce navigation and application styling with native panels, respecting managed-device restrictions.
5. **Phase 31 — OLED and accessibility (`UI-05`):** Record contrast, resource use, sleep, display changes and rollback on each available host.

**Exit:** A reproducible opt-in profile, completed comparison matrix, documented platform exceptions and verified restoration of the previous layouts.
