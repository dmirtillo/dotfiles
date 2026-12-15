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

## Active (Milestone v3.0 — Distributed Cross-Project Shared Memory: LLM-Wiki + Zensical)

### v2.0 Hygiene & Reconciliation
- [x] **HYG-05**: Narrow `OFFICECLI_SKIP_UPDATE=1` to Linux-only in Zsh (`dot_zshrc.tmpl`) and PowerShell (`profile.linux.ps1.tmpl`), removing the global macOS/Windows export from `Microsoft.PowerShell_profile.ps1.tmpl` while retaining it in `run_onchange_hydrate_office.sh.tmpl`.
- [x] **HYG-06**: Reconcile `.planning/REQUIREMENTS.md` so all completed v1.0–v2.0 items live under `## Validated` and `## Active` tracks only `v3.0` requirements.

### Architecture Decision & Design
- [ ] **MEM-01**: Produce an Architecture Decision Record (ADR) evaluating `dimitritholen/llm-wiki` (stdlib Python `.wiki/scripts/` + relative Markdown links + `.agents/skills/`, validated in the initial `work` Zensical prototype) vs `geronimo-iia/llm-wiki` (Rust MCP + Tantivy) or a hybrid, locking the canonical 100% open-source **LLM-Wiki + pure Zensical (`zensical.toml`, zero MkDocs)** layout across separate `work`/`personal` Git repositories (`zensical.toml` at repo root, `raw/` & `output/` outside `docs_dir`, `knowledge/`/`wiki/`, `schemas/`, `AGENTS.md` vs `.planning/` vs cross-project wiki boundaries).
- [ ] **MEM-02**: Lock and verify the conflict-safe multi-writer Git convention (per-topic/project pages, relative Markdown links instead of `[[wikilink]]` with code-block stripping, append-only `log/YYYY-MM-DD-<user>-<slug>.md` or ledger, Zensical native `awesome-nav`, `rumdl check` with `flavor = "mkdocs"`, zero MkDocs `hooks`/`gen-files`) and document the verified Zensical runtime invariants (`theme.font = false` for non-Google Fonts, `use_directory_urls = false`, `git-revision-date-localized` requiring `GIT_DEPTH: "0"` and committed `.md` files, `glightbox`, Mermaid, `minify`, `llmstxt` + `llms-full.txt`) across macOS and Arch Linux.
- [ ] **MEM-03**: Document the SSO and hosting topology (`oauth2-proxy` + Microsoft 365 Entra ID and/or S3/CloudFront static hosting with SSO for `work`, Tinyauth v5 forward-auth for `personal` on `frocetti`), strict process/config isolation preventing cross-wiki leakage between `work` and `personal`, and `opencode.db` / LLM endpoint isolation boundaries.

### Physical Isolation & Context Routing
- [ ] **ISO-01**: Add optional user-local prompts in `.chezmoi.toml.tmpl` (`work_wiki_repo`, `personal_wiki_repo`, `work_wiki_url`, `personal_wiki_url`, `work_project_dirs`, `personal_project_dirs`, `work_git_domains`) without hardcoding client/employer names or private URLs in git.
- [ ] **ISO-02**: Deploy `~/.config/opencode/memory-contexts.json` (`0600`) and fix `dot_gitconfig.tmpl` `includeIf` rules so work trees, custom-port SSH Git URLs, and symlinked macOS `CloudStorage` directories resolve deterministically.
- [ ] **ISO-03**: Implement a fail-closed context router CLI (`~/.local/bin/wiki-ctx`) that resolves canonical `realpath` and git remotes (including custom-port SSH Git remotes) to `work` or `personal`, and exits non-zero on unmapped or conflicting directories.
- [ ] **ISO-04**: Harden `.gitignore` and repo pre-commit / safety guards so cloned wikis, Zensical `static/` outputs, `.wiki/state.json` caches, Tantivy/SQLite indexes, `.mempalace*`, and memory scratch files cannot enter `dotfiles` or project repositories.

### Distributed Wiki & Zensical SSO Infrastructure
- [ ] **WIKI-01**: Provide a reusable OSS `llm-wiki` + pure Zensical scaffold (`zensical.toml` at root, parameterized light/dark `theme.css` template, `.rumdl.toml` `flavor = "mkdocs"`, `wiki.json`/`wiki.toml`, `schemas/`, `AGENTS.md`, `.github/copilot-instructions.md`, `.agents/skills/`, `raw/`/`output/` outside `docs_dir`, native `awesome-nav`, `llmstxt`, `glightbox`, Mermaid, `git-revision-date-localized`) usable to initialize separate `work` and `personal` wiki repositories (and optionally mount them as submodules).
- [ ] **WIKI-02**: Provide deployable 100% OSS deployment & CI/CD templates for `personal` (`zensical build --strict` static site behind Tinyauth v5 forward-auth + Forgejo/SSH Git remote on `frocetti`) and `work` (`zensical build --strict` behind `oauth2-proxy` Microsoft 365 Entra ID, plus credential-gated GitLab CI / GitHub Actions pipeline templates running `rumdl check`, wiki lint, and `zensical build --strict` -> S3/CloudFront static sync once cloud credentials/buckets are configured).
- [ ] **WIKI-03**: Provision a chezmoi-managed hydration and sync script (`wiki-sync`) that clones/updates configured `work` and `personal` wiki repositories (or initializes submodules cleanly) into physically separate local directories (`~/.local/share/opencode-memory/{work,personal}/wiki`, mode `0700`) with isolated per-context `llm-wiki` configs.
- [ ] **WIKI-04**: Support safe multi-user `wiki-sync` updates (`git pull --rebase` pre-write, conflict-safe retry or optional PR branch mode for `work`, CI `rumdl` + `llm-wiki` schema/lint + `zensical build --strict` checks, and graceful offline degradation when remote git is unreachable).

### OpenCode v2, MCP & GSD Lifecycle Integration
- [ ] **OCMEM-01**: Migrate `run_onchange_setup-opencode.sh.tmpl` from legacy flat `mcp.<name>` to OpenCode V2 `mcp.servers.<name>` schema, keeping existing Craft/OfficeCLI/GSD/Coolify servers intact and scoping work-only cloud MCPs (`gcp-cost`, `aws-pricing`) appropriately.
- [ ] **OCMEM-02**: Install `zensical` (`>=0.1.6`), `rumdl` (`>=0.4.2`), and selected `llm-wiki` runtime unpinned ("always latest") via `chezmoi` provisioning (`Brewfile`/`Pacfile` + `uv tool install --python 3.14`), disabling any global wiki MCP by default.
- [ ] **OCMEM-03**: Generate context-isolated `.opencode/opencode.jsonc` files (`pool: false`) at mapped `work` and `personal` root directories (outside project git repos) pointing only to that context's local wiki clone and isolated `llm-wiki` config.
- [ ] **OCMEM-04**: Add chezmoi-managed, dual-harness wiki skills and instructions (`.agents/skills/` `wiki-ingest`/`wiki-query`/`wiki-lint` + `AGENTS.md` + `.github/copilot-instructions.md` for both OpenCode and GitHub Copilot CLI, aligned with GSD lifecycle) while preserving Zsh startup `<120ms`.

### Verification & Documentation
- [ ] **VER-01**: Pass automated negative leak tests confirming zero `work` canary visibility from `personal` (including `llm-wiki` MCP/script config isolation), zero `personal` canary visibility from `work`, and fail-closed rejection on unmapped paths.
- [ ] **VER-02**: Pass multi-user concurrent sync simulation (`wiki-sync` parallel updates without `index.md` merge conflicts + clean `rumdl check`, wiki lint, and `zensical build --strict`), `chezmoi apply` idempotency, fresh-colleague onboarding simulation, dual-harness (OpenCode + Copilot CLI) skill smoke tests, and `hyperfine` Zsh startup check (`<120ms`).
- [ ] **VER-03**: Update `README.md` and `docs/` with complete architecture, CI/CD & SSO/S3 setup, and colleague onboarding instructions for sharing these dotfiles against separate team/personal Zensical + `llm-wiki` repos.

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
| MEM-01 | Phase 15 | Pending |
| MEM-02 | Phase 15 | Pending |
| MEM-03 | Phase 15 | Pending |
| ISO-01 | Phase 16 | Pending |
| ISO-02 | Phase 16 | Pending |
| ISO-03 | Phase 16 | Pending |
| ISO-04 | Phase 16 | Pending |
| WIKI-01 | Phase 17 | Pending |
| WIKI-02 | Phase 17 | Pending |
| WIKI-03 | Phase 17 | Pending |
| WIKI-04 | Phase 17 | Pending |
| OCMEM-01 | Phase 18 | Pending |
| OCMEM-02 | Phase 18 | Pending |
| OCMEM-03 | Phase 18 | Pending |
| OCMEM-04 | Phase 18 | Pending |
| VER-01 | Phase 19 | Pending |
| VER-02 | Phase 19 | Pending |
| VER-03 | Phase 19 | Pending |
