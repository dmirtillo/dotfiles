# Requirements

## Validated (v1.0–v2.0)

These requirements are already satisfied and verified in archived Phases 1–13:

- ✓ **DOCS-01, TOOL-01**: Structured documentation workflow and macOS/Arch `Brewfile`/`Pacfile` parity (Phase 1).
- ✓ **WIN-02, WIN-01**: Windows toolchain manifest (`Winfile`) and PowerShell profile parity (Phases 2–3; Windows host install still `human_needed`).
- ✓ **DEP-01**: Dependency tracking aligned with the "always latest" constraint (Phase 4).
- ✓ **BREW-01**: Automated `sync-brewfile` preserving headers and comments (Phase 5).
- ✓ **CORE-01, CORE-02, CORE-03**: Document processing and BYOK integrations (Phases 6–8; `office-*` wrappers and Gemini CLI later retired).
- ✓ **HYG-01..04**: Spike source dedupe, skill consolidation, and `.chezmoiignore`/`.gitignore` cleanup (Phase 9).
- ✓ **SEC-01..04**: Env-only API keys, `127.0.0.1` LiteLLM bind, lazy `CF_API_TOKEN`, cross-platform `get-secret` (Phase 10).
- ✓ **ZSH-01..04**: Startup-time calibration (`<120ms` budget), dead/duplicate alias cleanup, `sizeof` fix (Phase 11).
- ✓ **OC-01..05**: OpenCode & LiteLLM unpinned setup, `additional_drop_params`, `litellm-patch`, and loud `brew bundle` errors (Phase 12).
- ✓ **TOOL-02, TOOL-03**: `switch-models` sync and `run_onchange_hydrate_office.sh.tmpl` template hash fix (Phase 13).

---

## Active (Milestone v3.0 — Chezmoi Isolation, Scaffold & Wiki Sync)

> Wiki ADR/architecture (ex Phase 15), OpenCode/Copilot CLI/skills wiring (ex Phase 18), and verification/leak audit/team docs (ex Phase 19) are tracked in the dedicated wiki repository rather than `dotfiles`.

### v2.0 Hygiene & Reconciliation
- [x] **HYG-05**: Narrow `OFFICECLI_SKIP_UPDATE=1` to Linux-only in Zsh (`dot_zshrc.tmpl`) and PowerShell (`profile.linux.ps1.tmpl`), removing the global macOS/Windows export from `Microsoft.PowerShell_profile.ps1.tmpl` while retaining it in `run_onchange_hydrate_office.sh.tmpl`.
- [x] **HYG-06**: Reconcile `.planning/REQUIREMENTS.md` so all completed v1.0–v2.0 items live under `## Validated` and `## Active` tracks only `v3.0` requirements.

### Physical Isolation & Context Routing (Phase 16)
- [ ] **ISO-01**: Add optional user-local prompts in `.chezmoi.toml.tmpl` (`work_wiki_repo`, `personal_wiki_repo`, `work_wiki_url`, `personal_wiki_url`, `work_project_dirs`, `personal_project_dirs`, `work_git_domains`) without hardcoding client/employer names or private URLs in git.
- [ ] **ISO-02**: Deploy `~/.config/opencode/memory-contexts.json` (`0600`) and fix `dot_gitconfig.tmpl` `includeIf` rules so work trees, custom-port SSH Git URLs, and symlinked macOS `CloudStorage` directories resolve deterministically.
- [ ] **ISO-03**: Implement a fail-closed context router CLI (`~/.local/bin/wiki-ctx`) that resolves canonical `realpath` and git remotes (including custom-port SSH Git remotes) to `work` or `personal`, and exits non-zero on unmapped or conflicting directories.
- [ ] **ISO-04**: Harden `.gitignore` and repo pre-commit / safety guards so cloned wikis, Zensical `static/` outputs, `.wiki/state.json` caches, Tantivy/SQLite indexes, `.mempalace*`, and memory scratch files cannot enter `dotfiles` or project repositories.

### Distributed Wiki & Zensical SSO Infrastructure (Phase 17)
- [ ] **WIKI-01**: Provide a reusable OSS `llm-wiki` + pure Zensical scaffold (`zensical.toml` at root, parameterized light/dark `theme.css` template, `.rumdl.toml` `flavor = "mkdocs"`, `wiki.json`/`wiki.toml`, `schemas/`, `AGENTS.md`, `.github/copilot-instructions.md`, `.agents/skills/`, `raw/`/`output/` outside `docs_dir`, native `awesome-nav`, `llmstxt`, `glightbox`, Mermaid, `git-revision-date-localized`) usable to initialize separate `work` and `personal` wiki repositories (and optionally mount them as submodules).
- [ ] **WIKI-02**: Provide deployable 100% OSS deployment & CI/CD templates for `personal` (`zensical build --strict` static site behind Tinyauth v5 forward-auth + Forgejo/SSH Git remote on `frocetti`) and `work` (`zensical build --strict` behind `oauth2-proxy` Microsoft 365 Entra ID, plus credential-gated GitLab CI / GitHub Actions pipeline templates running `rumdl check`, wiki lint, and `zensical build --strict` -> S3/CloudFront static sync once cloud credentials/buckets are configured).
- [ ] **WIKI-03**: Provision a chezmoi-managed hydration and sync script (`wiki-sync`) that clones/updates configured `work` and `personal` wiki repositories (or initializes submodules cleanly) into physically separate local directories (`~/.local/share/opencode-memory/{work,personal}/wiki`, mode `0700`) with isolated per-context `llm-wiki` configs.
- [ ] **WIKI-04**: Support safe multi-user `wiki-sync` updates (`git pull --rebase` pre-write, conflict-safe retry or optional PR branch mode for `work`, CI `rumdl` + `llm-wiki` schema/lint + `zensical build --strict` checks, and graceful offline degradation when remote git is unreachable).

---

## Future Requirements (Deferred to v3.x / v4.0)

### v3.x (Shared Memory Extensions)
- **MEM-FUT-01**: Adopt Zensical's upcoming **Module API** / Rust **Zensical Markdown** / CLI **Project Model** and `llm-wiki` remote/REST enhancements as they graduate from early access.
- **MEM-FUT-02**: Optional local hybrid semantic embeddings or automated bidirectional export bridge to `mempalace` Temporal KG (`valid_from` / `valid_to`) if BM25/Tantivy + typed graph prove insufficient at scale.

### v4.0 (M365 Copilot Proxy Integration — `365-bridge`)
- **M365-01**: Provision `cramt/m365-copilot-proxy` (`~/.local/share/m365-copilot-proxy`, `pnpm` build) with macOS `LaunchAgent` (`com.m365.proxy.plist.tmpl`) and Linux `systemd` user service bound to `127.0.0.1:4141`, keeping `~/.config/opencode-m365/` MSAL/browser state outside git and providing a documented 2FA interactive login flow.
- **M365-02**: Wire verified `m365-*` models into `private_dot_config/private_litellm/config.yaml.tmpl` (forwarding to `http://127.0.0.1:4141/v1`, excluding `claude-sonnet` Starter) and `run_onchange_setup-opencode.sh.tmpl` (`cost: 0`).
- **M365-03**: Enforce M365 anti-`Disengaged` tool/prompt budget via an isolated lightweight OpenCode profile (`oc365` / `opencode.m365.json` and `gsd-surface` / MCP pruning decision) and verify end-to-end `tool_calls` and docs parity.

## Out of Scope

- **Single shared database with logical tags (`wing` filtering) or shared `llm-wiki` multi-wiki daemon across `work` and `personal`:** Excluded because un-scoped queries and `--cross-wiki` links risk leaking work IP into personal contexts.
- **MkDocs 1.x / Material for MkDocs (`mkdocs.yml`) runtime dependency:** Excluded in favor of pure **Zensical** (`zensical.toml`), avoiding the May 2027 Material EOL and double build maintenance.
- **Custom OAuth/OIDC MCP HTTP gateway for `llm-wiki`:** Excluded in `v3.0` in favor of Git SSO (work 365 / personal SSH or Forgejo) + Zensical static SSO (`oauth2-proxy` / Tinyauth forward-auth), avoiding custom auth middleware maintenance.
- **Proprietary SaaS memory backends or cloud vector DBs:** Excluded by the 100% OSS and data-sovereignty constraints.
- **Per-turn background observer LLMs:** Excluded to avoid API token burn, latency, and context bloat.
- **Storing memory databases or wiki clones inside the public `dotfiles` git repo:** Excluded to prevent leaking personal or work data.

---

## Traceability

| Requirement ID | Phase | Status |
|----------------|-------|--------|
| HYG-05 | Phase 14 | Complete |
| HYG-06 | Phase 14 | Complete |
| ISO-01 | Phase 16 | Pending |
| ISO-02 | Phase 16 | Pending |
| ISO-03 | Phase 16 | Pending |
| ISO-04 | Phase 16 | Pending |
| WIKI-01 | Phase 17 | Pending |
| WIKI-02 | Phase 17 | Pending |
| WIKI-03 | Phase 17 | Pending |
| WIKI-04 | Phase 17 | Pending |
