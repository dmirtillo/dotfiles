# Phase 18: Local Verification, Negative Leak Audit & Dotfiles Docs - Context

**Gathered:** 2026-12-16
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 18 validates the entire local `work`/`personal` isolation, `wiki-ctx`, `wiki-sync`, OpenCode V2 `mcp.servers` split, `chezmoi` portability/idempotency, `<120ms` Zsh startup budget, and cross-OS package parity (`zensical` + `rumdl`), and updates `dotfiles` documentation strictly for local workstation setup (`VER-01`, `VER-02`).

</domain>

<decisions>
## Implementation Decisions

### Automated Negative Leak & Isolation Suite (`VER-01`)
- **D-01:** Deliver a reusable, git-tracked verification script (e.g., `tests/verify-isolation.sh`, NOT placed under `.planning/scripts/` which is gitignored) running inside an isolated `$TMPDIR` sandbox so both maintainers and colleagues can re-run verification anytime.
- **D-02:** The suite must verify:
  - Canary isolation: a `WORK_CANARY` inside the simulated `work` wiki/context is unreachable from `personal`, and a `PERSONAL_CANARY` inside `personal` is unreachable from `work`.
  - Fail-closed routing: `wiki-ctx` resolves `work`, `personal`, and symlinked `CloudStorage`-style paths deterministically, while exiting non-zero on unmapped directories and path/remote conflicts (`github.com` allowed in `work`, private personal or work domains enforced per Phase 16 rules).
  - Git identity routing: `work_email` activates inside `work/` (including symlinks and custom-port SSH remotes), `git_email` inside `personal/`, and `~/.gitconfig-local` / repo-local overrides continue working.
  - OpenCode V2 MCP split: global `~/.config/opencode/opencode.json` uses V2 `mcp.servers` with zero wiki MCP and `aws-pricing`, `gcp-cost`, `coolify` disabled globally; `work` context enables `aws-pricing` + `gcp-cost` (not `coolify`); `personal` context enables `coolify` (not `aws-pricing`/`gcp-cost`).
  - Public repo hygiene scan: verify `dotfiles` git tree contains zero private company/client names, private URLs, or tracked memory/wiki artifacts.

### Fresh-Colleague Simulation, Performance & Cross-OS Parity (`VER-02`)
- **D-03:** Test fresh-colleague template rendering across 4 profiles in an isolated temp `HOME`: empty/skipped contexts, `personal`-only, `work`-only, and full `work` + `personal`.
- **D-04:** Verify `chezmoi apply` idempotency (second run produces zero diff), Zsh startup `<120ms` via `hyperfine -N --warmup 3 zsh -i -c exit`, and cross-OS `Brewfile`/`Pacfile` parity for unpinned `zensical` and `rumdl`.

### Dotfiles Documentation Scope (`VER-02`)
- **D-05:** Update `README.md`, `docs/INSTALLATION.md`, `docs/FEATURES.md`, `docs/CHEATSHEET.md`, and `docs/TROUBLESHOOTING.md` concisely for local workstation usage (`chezmoi` context prompts, `~/projects/{work,personal}`, `wiki-ctx`, `wiki-sync`, `~/.gitconfig-local`, OpenCode V2 MCP splitting, and running the verification script). Keep all docs strictly free of company/client names and remote wiki hosting/SSO details.

### Claude's Discretion
- Exact script path/naming (`tests/verify-isolation.sh` vs `scripts/verify-isolation.sh`) and assertion helpers.
- Exact wording and section structure across `README.md` and `docs/*.md`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Prior Phase Contexts
- `.planning/phases/16-chezmoi-contexts-physical-isolation-router/16-CONTEXT.md` — Phase 16 contracts (`ISO-01`..`ISO-04`)
- `.planning/phases/17-local-wiki-hydration-opencode-v2-context-wiring/17-CONTEXT.md` — Phase 17 contracts (`LOCAL-01`, `LOCAL-02`, `OCMEM-01`, `OCMEM-02`)

### Repository Docs & Manifests
- `README.md` — Top-level overview
- `docs/INSTALLATION.md` — Onboarding & `chezmoi init` documentation
- `docs/FEATURES.md` — Feature documentation
- `docs/CHEATSHEET.md` — Quick command reference
- `docs/TROUBLESHOOTING.md` — Common troubleshooting steps
- `Brewfile` & `Pacfile` — macOS / Arch package parity manifests
- `.gitignore` — Note `.planning/scripts/` is gitignored; reusable tests must live outside it
- `.planning/REQUIREMENTS.md` & `.planning/ROADMAP.md` — `VER-01`, `VER-02` success criteria

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `Brewfile` & `Pacfile`: Already carry unpinned `zensical` and `rumdl` entries.
- `docs/*.md`: Well-structured modular docs ready for concise local-env sections.

### Established Patterns
- Performance budget verified with `hyperfine -N --warmup 3 zsh -i -c exit` (<120ms).
- `chezmoi execute-template` and `chezmoi diff` used for template verification.

### Integration Points
- Verification script exercises all Phase 16 (`wiki-ctx`, `dot_gitconfig.tmpl`, `memory-contexts.json`, guards) and Phase 17 (`wiki-sync`, OpenCode V2 `mcp.servers`, `.opencode/opencode.jsonc`) outputs end to end.

</code_context>

<specifics>
## Specific Ideas

- Keep the verification script permanently tracked in git so regressions can be caught after future `dotfiles` or OpenCode updates.

</specifics>

<deferred>
## Deferred Ideas

- Re-running verification against `LOCAL-02` once the work wiki ADR locks the `llm-wiki` runtime (`MEM-FUT-01`).
- Milestone v4.0 (`365-bridge` M365 Copilot proxy integration).

</deferred>

---

*Phase: 18-Local Verification, Negative Leak Audit & Dotfiles Docs*
*Context gathered: 2026-12-16*
