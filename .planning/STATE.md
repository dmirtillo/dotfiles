---
gsd_state_version: "1.0"
milestone: v3.0
current_phase: 16
current_phase_name: Chezmoi Contexts, Physical Isolation & Router
status: planning
stopped_at: Phases 16, 17, 18 contexts gathered — ready to plan Phase 16
last_updated: "2026-12-16T11:09:23.874Z"
last_activity: 2026-12-16
last_activity_desc: "Realigned dotfiles v3.0 to local env only (Phases 16–18: isolation/router, local wiki-sync + OpenCode V2, local verification), moved S3/SSO & multi-writer to work wiki planning, deferred dual-runtime choice"
state_head: 30ef4e51f052eee491c6a3f0e6ad7a95fe510efc
progress:
  total_phases: 4
  completed_phases: 1
  total_plans: 1
  completed_plans: 1
milestone_name: Cross-Project Shared Memory (Work / Personal)
---

# Project State

## Current Position

Phase: 16 (Chezmoi Contexts, Physical Isolation & Router) — ready to discuss
Plan: —
Status: Phase 14 complete; v3.0 realigned strictly to local env config (Phases 16–18); remote SSO/S3/multi-writer moved to wiki repo; dual-runtime deferred pending work wiki ADR
Last activity: 2026-12-16 — Realigned dotfiles v3.0 to local env only (Phases 16–18: isolation/router, local wiki-sync + OpenCode V2, local verification), moved S3/SSO & multi-writer to work wiki planning, deferred dual-runtime choice

### Quick Tasks Completed

| # | Description | Date | Commit | Directory |
|---|-------------|------|--------|-----------|
| 260416-p1m | install this skill for opencode: curl -fsSL https://officecli.ai/SKILL.md | 2026-04-16 | ec7ce6a | [260416-p1m-install-this-skill-for-opencode-curl-fss](./quick/260416-p1m-install-this-skill-for-opencode-curl-fss/) |
| 260527-o1u | what happened to the aws cost mcp server? | 2026-05-27 | - | [260527-o1u-what-happened-to-the-aws-cost-mcp-server](./quick/260527-o1u-what-happened-to-the-aws-cost-mcp-server/) |
| 260529-hvy | can you check for the availability of claude-opus-4.8 | 2026-05-29 | - | [260529-hvy-can-you-check-for-the-availability-of-cl](./quick/260529-hvy-can-you-check-for-the-availability-of-cl/) |
| 260529-hvy | can you check for the availability of claude-opus 4.8 and substitute it wherever necessary? | 2026-05-29 | c15454a | [260529-hvy-can-you-check-for-the-availability-of-cl](./quick/260529-hvy-can-you-check-for-the-availability-of-cl/) |
| 260529-hvy | can you restart litellm or check if now it responds correctly? | 2026-05-29 | 6d773c8 | [260529-hvy-restart-litellm-or-check-if-it-responds-correctly](./quick/260529-hvy-restart-litellm-or-check-if-it-responds-correctly/) |
| 260603-fj7 | can you copy all the confs for gemini to antigravity cli? make a new template for it, also test after that all is working fine (skills, mcps etc) | 2026-06-03 | d62c14f | [260603-fj7-can-you-copy-all-the-confs-for-gemini-to](./quick/260603-fj7-can-you-copy-all-the-confs-for-gemini-to/) |
| 260604-hmr | replace docker and docker-desktop brewfile with colima? and add necessary aliases for mac os on zsh | 2026-06-04 | 6bedd29 | [260604-hmr-replace-docker-and-docker-desktop-brewfi](./quick/260604-hmr-replace-docker-and-docker-desktop-brewfi/) |
| 260604-hr1 | Stop and remove docker desktop and install colima | 2026-06-04 | - | [260604-hr1-stop-and-remove-docker-docker-desktop-an](./quick/260604-hr1-stop-and-remove-docker-docker-desktop-an/) |
| 260610-fy2 | can you replace update script for openspec on mac with npm install -g @fission-ai/openspec@latest --dangerously-allow-all-scripts ? | 2026-06-10 | c5de714 | [260610-fy2-can-you-replace-update-script-for-opensp](./quick/260610-fy2-can-you-replace-update-script-for-opensp/) |
| 260624-ev7 | i want to install ponytail globally https://github.com/DietrichGebert/ponytail, can you tell me if this can be done and how? | 2026-06-24 | cfef3cc | [260624-ev7-i-want-to-install-ponytail-globally-http](./quick/260624-ev7-i-want-to-install-ponytail-globally-http/) |
| 260624-gi5 | can you make sure that the project id is not hardcoded in the template but gets asked during setup? | 2026-06-24 | 9cdcd74 | [260624-gi5-can-you-make-sure-that-the-project-id-is](./quick/260624-gi5-can-you-make-sure-that-the-project-id-is/) |
| 260914-obs | fix the gcp-cost mcp | 2026-09-14 | 0a3837c | [260914-obs-fix-the-gcp-cost-mcp](./quick/260914-obs-fix-the-gcp-cost-mcp/) |
| 260914-orp | install microsoft markitdown for linux | 2026-09-14 | f8fcca0 | [260914-orp-install-microsoft-markitdown-for-linux](./quick/260914-orp-install-microsoft-markitdown-for-linux/) |
| 260914-p2r | check if tools installed with uv can be installed with aur or mise | 2026-09-14 | 22e115d | [260914-p2r-check-if-tools-installed-with-uv-can-be-](./quick/260914-p2r-check-if-tools-installed-with-uv-can-be-/) |
| 260921-dgi | check if fable 5.1 is available from vertex ai endpoint global | 2026-09-21 | 9b99eb4 | [260921-dgi-check-if-fable-5-1-is-available-from-ver](./quick/260921-dgi-check-if-fable-5-1-is-available-from-ver/) |
| 260921-l31 | add losslesscut-bin bin to aur pacfile and brewfile | 2026-09-21 | 41bc016 | [260921-l31-add-losslesscut-bin-bin-to-aur-pacfile-a](./quick/260921-l31-add-losslesscut-bin-bin-to-aur-pacfile-a/) |
| 261002-erj | remove cask boltai as i dont have a license anymore | 2026-10-02 | 5478b11 | [261002-erj-remove-cask-boltai-as-i-dont-have-a-lice](./quick/261002-erj-remove-cask-boltai-as-i-dont-have-a-lice/) |
| 261002-u1m | review recent tasks and update documentation accordingly | 2026-10-02 | edd0f65 | [261002-u1m-review-recent-tasks-and-update-documentation-accordingly](./quick/261002-u1m-review-recent-tasks-and-update-documentation-accordingly/) |
| 261002-pon | fix opencode plugin error for ponytail | 2026-10-02 | 5c5e465 | [261002-pon-fix-opencode-plugin-error-ponytail](./quick/261002-pon-fix-opencode-plugin-error-ponytail/) |
| 261016-pws | set up powershell on mac and test it from ghostty tmux terminal | 2026-10-16 | 2e5a0e9 | [261016-pws-setup-powershell-on-mac](./quick/261016-pws-setup-powershell-on-mac/) |
| 261104-vtx | update vertex models on litellm and opencode (add deepseek 4.1 flash, grok 4.7, haiku 5.5, sonnet 5.5, add costs) | 2026-11-04 | a91dddb | [261104-vtx-update-vertex-models-litellm-opencode](./quick/261104-vtx-update-vertex-models-litellm-opencode/) |
| 261104-craft | install craft suite (gridcraft, pdfcraft, wordcraft, deckcraft, photocraft), drop artcraft launcher, wire craft mcp servers | 2026-11-04 | 0fb2871 | [261104-craft-app-suite-and-mcp](./quick/261104-craft-app-suite-and-mcp/) |
| 261116-g4m | add gemini 4 carbon and gemini 4 hydrogen to litellm and opencode with verified gcp billing catalog pricing | 2026-11-16 | - | [261116-g4m-add-gemini-4-carbon-and-hydrogen](./quick/261116-g4m-add-gemini-4-carbon-and-hydrogen/) |
| 261214-kiri | install kiri cask and replace colima in brewfile, zsh, powershell, and docs | 2026-12-14 | 073b5e9 | [261214-kiri-install-and-configure-kiri](./quick/261214-kiri-install-and-configure-kiri/) |

Last activity: 2026-12-14 - Completed quick task 261214-kiri: install and configure kiri replacing colima
| 2026-05-27 | fast | Change tmuxai plugin to gemini 3.5 | ✅ |
| 2026-05-27 | fast | Revert tmuxai gemini-pro to 3.1-pro-preview | ✅ |
| 2026-05-29 | fast | claude opus 4.8 should be the only available, is it working? i dont care for older versions of the model | ✅ |
| 2026-05-29 | fast | set the endpoint to global instead of us | ✅ |
| 2026-06-01 | fast | fix aws mcp using uvx instead of npx | ✅ |
| 2026-06-01 | fast | fix aws mcp using uvx instead of npx in gemini settings | ✅ |
| 2026-06-01 | fast | add OPENCODE_DANGEROUSLY_SKIP_PERMISSIONS=true to env vars | ✅ |
| 2026-06-03 | fast | force apply antigravity-cli config via chezmoi apply | ✅ |
| 2026-07-01 | fast | Update gsd, opencode, brew, and npm dependencies | ✅ |
| 2026-07-01 | fast | Move test scripts out of root to .planning/scripts | ✅ |

## Session

**Last session:** 2026-12-16T11:09:23.815Z
**Stopped at:** Phases 16, 17, 18 contexts gathered — ready to plan Phase 16
**Resume file:** .planning/phases/16-chezmoi-contexts-physical-isolation-router/16-CONTEXT.md

### Next Session

- Phase 2 (Windows toolchain) still `human_needed` — verify on a Windows host.
- Next: Phase 16 (`Chezmoi Contexts, Physical Isolation & Router`) — configure `.chezmoi.toml.tmpl`, `memory-contexts.json`, `dot_gitconfig.tmpl` `includeIf` (flat, custom-port SSH, symlinked `CloudStorage`), `~/.local/bin/wiki-ctx`, and `.gitignore`/pre-commit guards; followed by Phase 17 (`Local Wiki Hydration, OpenCode V2 & Context Wiring`) and Phase 18 (`Local Verification, Negative Leak Audit & Dotfiles Docs`).
- Planned after v3.0: Milestone v4.0 (`M365 Copilot Proxy Integration`, ref `../365-bridge/DOTFILES-INTEGRATION.md`).
