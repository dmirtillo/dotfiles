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

## Active (Milestone v3.0 — Local Env Isolation, Wiki Hydration & OpenCode V2)

> `dotfiles` configures **only the local workstation environment** (physical isolation, `wiki-ctx`, local `wiki-sync`, OpenCode V2 `mcp.servers`, context-isolated `.opencode/opencode.jsonc`, and local negative leak audit). Remote Zensical hosting/SSO (`oauth2-proxy`, Tinyauth, S3/CloudFront), CI/CD pipelines, and multi-writer wiki internals live in the dedicated wiki repositories. Dual `llm-wiki` runtime selection (`dimitritholen` Python `.wiki/` vs `geronimo-iia` Rust MCP) is deferred as an open point pending the work wiki ADR.

### v2.0 Hygiene & Reconciliation
- [x] **HYG-05**: Narrow `OFFICECLI_SKIP_UPDATE=1` to Linux-only in Zsh (`dot_zshrc.tmpl`) and PowerShell (`profile.linux.ps1.tmpl`), removing the global macOS/Windows export from `Microsoft.PowerShell_profile.ps1.tmpl` while retaining it in `run_onchange_hydrate_office.sh.tmpl`.
- [x] **HYG-06**: Reconcile `.planning/REQUIREMENTS.md` so all completed v1.0–v2.0 items live under `## Validated` and `## Active` tracks only `v3.0` requirements.

### Physical Isolation & Context Routing (Phase 16)
- [x] **ISO-01**: Add optional user-local prompts in `.chezmoi.toml.tmpl` (`work_wiki_repo`, `personal_wiki_repo`, `work_project_dirs`, `personal_project_dirs`, `work_git_domains`) without hardcoding client/employer names or private remote URLs in git.
- [x] **ISO-02**: Deploy `~/.config/opencode/memory-contexts.json` (`0600`) and fix `dot_gitconfig.tmpl` `includeIf` rules (`gitdir:` canonical `realpath` for macOS `CloudStorage` symlinks and `hasconfig:remote.*.url:` for custom-port SSH Git URLs) so work trees resolve deterministically.
- [x] **ISO-03**: Implement a fail-closed context router CLI (`~/.local/bin/wiki-ctx`) that resolves canonical `realpath` and git remotes (including custom-port SSH Git remotes) to `work` or `personal`, and exits non-zero on unmapped or conflicting directories.
- [x] **ISO-04**: Harden `.gitignore` and repo pre-commit / safety guards so cloned wikis, Tantivy/SQLite indexes, `.mempalace*`, and memory scratch files cannot enter `dotfiles` or project repositories (without blocking tracked wiki metadata inside dedicated wiki repos).

### Local Wiki Hydration, OpenCode V2 & Context Wiring (Phase 17)
- [x] **LOCAL-01**: Provision a chezmoi-managed local hydration and sync script (`~/.local/bin/wiki-sync`) that syncs/verifies physically separate local `work` and `personal` wiki repos (supporting remote-backed `work` clones via safe `git pull --rebase` + offline fallback, as well as local-only `personal` repos without a remote yet).
- [ ] **LOCAL-02**: *(Deferred open point pending work wiki ADR)* Wire the local `personal` wiki Zensical + selected `llm-wiki` runtime (`zensical` + `rumdl` already provisioned unpinned via `Brewfile`/`Pacfile`).
- [x] **OCMEM-01**: Migrate `run_onchange_setup-opencode.sh.tmpl` from legacy flat `mcp.<name>` (`delete config.mcp.servers;`) to **OpenCode V2 `mcp.servers.<name>`**, keeping existing Craft/OfficeCLI/GSD/Coolify servers intact and scoping work-only cloud MCPs (`gcp-cost`, `aws-pricing`) cleanly. *(Prerequisite for Milestone v4.0 `365-bridge`.)*
- [x] **OCMEM-02**: Generate context-isolated `.opencode/opencode.jsonc` files (`pool: false`) at mapped `work` and `personal` root directories (outside project git repos) pointing strictly to that context's local wiki, keeping global wiki MCP disabled in `~/.config/opencode/opencode.json` and Zsh startup `<120ms`.

### Local Verification, Negative Leak Audit & Dotfiles Docs (Phase 18)
- [x] **VER-01**: Pass automated negative leak tests confirming zero `work` canary visibility from `personal` (including OpenCode V2 MCP & context-root `.opencode/opencode.jsonc` isolation), zero `personal` canary visibility from `work`, and fail-closed rejection on unmapped paths.
- [x] **VER-02**: Pass `chezmoi apply` idempotency, fresh-colleague onboarding simulation, `hyperfine` Zsh startup check (`<120ms`), cross-OS package parity (`zensical` + `rumdl`), and update `README.md` / `docs/` for local environment configuration only.

---

## Future Requirements (v3.x through v6.0)

### v3.x (Shared Memory Extensions)
- **MEM-FUT-01**: Reconcile the local `personal` wiki and `dotfiles` `LOCAL-02` with the finalized `llm-wiki` runtime chosen by the work wiki ADR (`dimitritholen` Python `.wiki/` vs `geronimo-iia` Rust MCP vs hybrid), and adopt Zensical's upcoming **Module API** / Rust **Zensical Markdown** / CLI **Project Model** as they graduate.
- **MEM-FUT-02**: Optional local hybrid semantic embeddings or automated bidirectional export bridge to `mempalace` Temporal KG (`valid_from` / `valid_to`) if BM25/Tantivy + typed graph prove insufficient at scale.

### v4.0 (M365 Copilot Proxy Integration — `365-bridge`)
- **M365-01**: Provision `cramt/m365-copilot-proxy` (`~/.local/share/m365-copilot-proxy`, `pnpm` build) with macOS `LaunchAgent` (`com.m365.proxy.plist.tmpl`) and Linux `systemd` user service bound to `127.0.0.1:4141`, keeping `~/.config/opencode-m365/` MSAL/browser state outside git and providing a documented 2FA interactive login flow.
- **M365-02**: Wire verified `m365-*` models into `private_dot_config/private_litellm/config.yaml.tmpl` (forwarding to `http://127.0.0.1:4141/v1`, excluding `claude-sonnet` Starter) and `run_onchange_setup-opencode.sh.tmpl` (`cost: 0`).
- **M365-03**: Enforce M365 anti-`Disengaged` tool/prompt budget via an isolated lightweight OpenCode profile (`oc365` / `opencode.m365.json` and `gsd-surface` / MCP pruning decision) and verify end-to-end `tool_calls` and docs parity.

### v5.0 — Windows Native Toolchain

- **WIN-03**: Test standard-user UAC acceptance and cancellation, Chocolatey success, WinGet fallback and nonzero failure on a clean host. Keep the Phase 2 UAT pending until observed.
- **WIN-04**: Verify every Winfile executable and PowerShell shortcut after a PATH change in a fresh shell using `tests/windows-targets.ps1 -Installed`; preserve existing language runtimes.
- **WIN-05**: Reproduce GSD CLI and MCP state access from a fresh Windows profile, preserving unrelated OpenCode settings and separating work and personal contexts. Document unsupported optional integrations.
- **WIN-06**: Verify `chezmoi verify`, an empty second diff and rollback without changing SSH, Zsh or unrelated local data. Document intentional removals before applying.
- **WIN-07 — OpenCode Desktop ↔ TUI parity** (Phase 25.1):
  - Install or locate both clients, record versions, and confirm they resolve the same worktree and [shared service](https://opencode.ai/docs/cli#background-service) under the same Windows user. Test launch from Start and PowerShell after sign-in.
  - Compare effective models, providers, agents, skills, commands, permissions and MCP tools using the same [shared configuration](https://opencode.ai/docs/config). Keep work and personal contexts isolated; never sync credentials, session databases or service state through chezmoi.
  - Start a disposable session in Desktop, resume it in the TUI, read the same GSD milestone and pending todo, then return to Desktop and verify history and an approval prompt. Repeat starting in the TUI. Record any unsupported operation and a safe fallback; do not mark unverified parity as passed.
  - Keep Desktop as the preferred graphical entry point. Use dark mode in each client, Mocha where supported. Manage terminal-only keybindings and appearance in [cli.json](https://opencode.ai/docs/cli/config); document Desktop settings separately. Preserve existing preferences and verify rollback.

### v6.0 — Unified Desktop UI

- **UI-01**: Compare dark-only A/B prototypes using maintained components, recording upstream activity, compatibility and rationale for selection.
- **UI-02**: Share Catppuccin Mocha/Mauve colors, typography and spacing with host opt-in and solid fallbacks. Preserve Ghostty/tmux behavior and disable automatic light-mode switching in managed themes.
- **UI-03**: Verify top bar, auto-hiding dock and consistent styling for all eight Gadgets. Keep the Italian Monday-first month calendar visible in the secondary column during tiled work. Preserve original layout, Nilesoft and Winhance.
- **UI-04**: Verify equivalent navigation and dark app themes on CachyOS Plasma and macOS; document native differences and the single-display fallback.
- **UI-05**: Verify 4.5:1 normal text and 3:1 essential indicators, keyboard access, OLED sleep, fullscreen recovery, display reconnection and rollback. Compare idle CPU/GPU use against baseline.

## Out of Scope

- **Remote Zensical hosting, SSO (`oauth2-proxy` / Entra ID / Tinyauth v5), AWS S3/CloudFront deploy, and CI/CD pipelines:** Managed inside the dedicated wiki repositories, not in `dotfiles`.
- **Multi-writer wiki internals (`.wiki/state.json`, `index.md`, `log.md` conflict resolution):** Managed inside the dedicated wiki repository planning.
- **Single shared database with logical tags (`wing` filtering) or shared `llm-wiki` multi-wiki daemon across `work` and `personal`:** Excluded because un-scoped queries and `--cross-wiki` links risk leaking work IP into personal contexts.
- **MkDocs 1.x / Material for MkDocs (`mkdocs.yml`) runtime dependency:** Excluded in favor of pure **Zensical** (`zensical.toml`), avoiding the May 2027 Material EOL and double build maintenance.
- **Proprietary SaaS memory backends or cloud vector DBs:** Excluded by the 100% OSS and data-sovereignty constraints.
- **Per-turn background observer LLMs:** Excluded to avoid API token burn, latency, and context bloat.
- **Storing memory databases or wiki clones inside the public `dotfiles` git repo:** Excluded to prevent leaking personal or work data.

---

## Traceability

| Requirement ID | Phase | Status |
|----------------|-------|--------|
| HYG-05 | Phase 14 | Complete |
| HYG-06 | Phase 14 | Complete |
| ISO-01 | Phase 16 | Complete |
| ISO-02 | Phase 16 | Complete |
| ISO-03 | Phase 16 | Complete |
| ISO-04 | Phase 16 | Complete |
| LOCAL-01 | Phase 17 | Complete |
| LOCAL-02 | Phase 17 (Deferred/Open) | Deferred (MEM-FUT-01) |
| OCMEM-01 | Phase 17 | Complete |
| OCMEM-02 | Phase 17 | Complete |
| VER-01 | Phase 18 | Complete |
| VER-02 | Phase 18 | Complete |
