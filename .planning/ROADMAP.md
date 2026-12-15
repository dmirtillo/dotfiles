# Project Roadmap — Milestone v3.0

**Milestone:** v3.0 — Chezmoi Isolation, Zensical Scaffold & Wiki Sync (Work / Personal)  
**3 active/completed phases (Phases 14, 16, 17)** | **10 requirements mapped** | Phase 14 complete (2/10 requirements)

> **Note:** Phases 1–13 (Milestones v1.0–v2.0) are complete and archived in `.planning/milestones/archived-20261214-phases/`. Former Phases 15 (ADR & Wiki Design), 18 (OpenCode/Copilot/Skills Wiring), and 19 (Verification, Leak Audit & Docs) have been moved out of `dotfiles` into the dedicated wiki repository planning.

---

## Overview

| # | Phase | Goal | Requirements | Success Criteria |
|---|-------|------|--------------|------------------|
| 14 | v2.0 Hygiene & Requirements Reconciliation | Close open v2.0 follow-ups (`OFFICECLI_SKIP_UPDATE` scope and `REQUIREMENTS.md` reconciliation). | HYG-05, HYG-06 | 3 |
| 16 | Chezmoi Contexts, Physical Isolation & Router | Parameterize colleague-portable wiki configs in chezmoi and enforce fail-closed physical work/personal isolation. | ISO-01, ISO-02, ISO-03, ISO-04 | 4 |
| 17 | Distributed Wiki Scaffold, Zensical SSO & Sync | Provide pure Zensical + Entra ID / Tinyauth deploy templates and conflict-safe `wiki-sync` across separate repos/submodules. | WIKI-01, WIKI-02, WIKI-03, WIKI-04 | 4 |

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

**Goal:** Enable any colleague using these `chezmoi` dotfiles to configure their own remote `work` and `personal` wiki endpoints locally while guaranteeing fail-closed physical isolation.  
**Depends on:** Phase 14  
**Requirements:** ISO-01, ISO-02, ISO-03, ISO-04  
**Success criteria:**
1. `.chezmoi.toml.tmpl` prompts optionally for `work_wiki_repo`, `personal_wiki_repo`, `work_wiki_url`, `personal_wiki_url`, `work_project_dirs`, `personal_project_dirs`, and `work_git_domains` without storing any private company/client names in git.
2. `chezmoi apply` generates `~/.config/opencode/memory-contexts.json` (`0600`) and fixes `dot_gitconfig.tmpl` `includeIf` matching across flat, custom-port SSH remote, and symlinked macOS `CloudStorage` project roots.
3. `~/.local/bin/wiki-ctx` resolves canonical `realpath` + git remotes (including custom-port SSH Git remotes) deterministically to `work` or `personal`, and exits non-zero (fail-closed) on unmapped or ambiguous directories.
4. `.gitignore` and git pre-commit checks block accidental commits of wiki clones, `static/` Zensical outputs, `.wiki/state.json` caches (outside wiki repos), Tantivy/SQLite indexes, `.mempalace*`, or exported memory artifacts into `dotfiles` or project repos.

---

### Phase 17: Distributed Wiki Scaffold, Zensical SSO & Sync

**Goal:** Deliver reusable pure Zensical + `llm-wiki` + SSO/CI deployment templates for separate repositories (optionally importable as Git submodules) and a conflict-safe multi-user Git sync workflow for both `work` and `personal` wikis.  
**Depends on:** Phase 16  
**Requirements:** WIKI-01, WIKI-02, WIKI-03, WIKI-04  
**Success criteria:**
1. A reusable OSS `llm-wiki` + pure Zensical scaffold (`zensical.toml` at root, light/dark `theme.css` template, `.rumdl.toml` `flavor = "mkdocs"`, `wiki.json`/`wiki.toml`, `schemas/`, `AGENTS.md`, `.github/copilot-instructions.md`, `.agents/skills/`, `raw/`/`output/` outside `docs_dir`, native `awesome-nav`, `llmstxt`, `glightbox`, Mermaid, `git-revision-date-localized`) builds cleanly via `zensical build --strict` and passes `rumdl check` + `llm-wiki` lint with zero broken internal links.
2. Deployable Docker Compose / reverse-proxy and CI/CD templates exist for `personal` (`zensical build --strict` + Tinyauth v5 forward-auth on `frocetti`) and `work` (`zensical build --strict` + `oauth2-proxy` Microsoft 365 Entra ID, plus credential-gated GitLab CI / GitHub Actions S3/CloudFront pipeline templates), using 100% open-source tooling.
3. `~/.local/bin/wiki-sync` hydrates configured `work` and `personal` separate repos (or submodules) into physically isolated directories (`~/.local/share/opencode-memory/{work,personal}/wiki`, mode `0700`) with isolated per-context `llm-wiki` configs.
4. Concurrent `wiki-sync` updates perform pre-write `git pull --rebase`, use conflict-safe per-topic / per-session log files (with optional PR branch mode for `work`), and degrade gracefully without blocking work when offline.

---

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 14. v2.0 Hygiene & Requirements Reconciliation | 1/1 | Complete | 2026-12-14 |
| 16. Chezmoi Contexts, Physical Isolation & Router | 0/0 | Next | — |
| 17. Distributed Wiki Scaffold, Zensical SSO & Sync | 0/0 | Not started | — |

---

## Planned Milestones

### Milestone v4.0 — M365 Copilot Proxy Integration (`365-bridge`)

**Status:** Planned (queued after Milestone v3.0)  
**Source reference:** `../365-bridge/DOTFILES-INTEGRATION.md` (`cramt/m365-copilot-proxy`)  
**Depends on:** Milestone v3.0 (plus OpenCode V2 `mcp.servers` migration)

**Proposed Phases:**
1. **Phase 20 — Proxy Provisioning & Service Daemons:** Clone/build `cramt/m365-copilot-proxy` into `~/.local/share/m365-copilot-proxy`, deploy `private_Library/LaunchAgents/com.m365.proxy.plist.tmpl` (macOS) and user `systemd` unit (Linux) bound to `127.0.0.1:4141`, plus 2FA re-auth helper keeping `~/.config/opencode-m365/` outside git.
2. **Phase 21 — LiteLLM & OpenCode Model Wiring:** Add `m365-*` routes (`m365-claude-sonnet-5`, `m365-claude-sonnet-5.5`, `m365-claude-auto`, `m365-claude-opus`, `m365-claude-opus-4.8`, `m365-gpt-6.2-sol`, `m365-gpt-5.5-think-deeper`) to `private_dot_config/private_litellm/config.yaml.tmpl` and zero-cost model entries to `run_onchange_setup-opencode.sh.tmpl`.
3. **Phase 22 — Anti-`Disengaged` Tool Budget & Verification:** Deploy lightweight M365 OpenCode profile/alias (`oc365` with minimal MCPs / `gsd-surface` alignment, optionally pruning unused Office/Craft MCPs), validate live `tool_calls` + throttling settings (`M365_AVOID_THROTTLING=1`), and update `docs/` + `README.md`.
