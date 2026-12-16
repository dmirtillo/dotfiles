---
phase: 17-local-wiki-hydration-opencode-v2-context-wiring
plan: 02
subsystem: opencode
tags: [opencode-v2, mcp, jsonc, cloudstorage, isolation, chezmoi]

requires:
  - phase: 16-chezmoi-contexts-physical-isolation-router
    provides: memory-contexts.json, wiki-ctx symlink_project_dir detection
provides:
  - OpenCode V2 mcp.servers migration in run_onchange_setup-opencode.sh.tmpl
  - Context-isolated .opencode/opencode.jsonc generation at work/personal roots
  - Symlink-aware OPENCODE_CONFIG injection in dot_zshrc.tmpl opencode() wrapper
  - Automated OpenCode V2 & context isolation test suite in tests/test_opencode_v2_contexts.sh
affects: [18-local-verification, v4.0-365-bridge]

tech-stack:
  added: []
  patterns:
    - "OpenCode V2 mcp.servers.<name> schema with full local/remote server definitions in context overrides"
    - "CloudStorage / OneDrive and .git root exclusion guards for .opencode/opencode.jsonc generation"
    - "Logical PWD -> OPENCODE_CONFIG + --standalone injection for symlinked CloudStorage directories"

key-files:
  created:
    - tests/test_opencode_v2_contexts.sh
  modified:
    - run_onchange_setup-opencode.sh.tmpl
    - dot_zshrc.tmpl

key-decisions:
  - "Emit full valid OpenCode V2 server objects (type + command/url + disabled + pool: false) in .opencode/opencode.jsonc because opencode v2.5.1 drops partial { disabled: false } overrides."
  - "Inject OPENCODE_CONFIG and --standalone in dot_zshrc.tmpl opencode() only when wiki-ctx reports symlink_project_dir, keeping non-symlink sessions connected to the managed service and keeping Zsh startup at 90.8ms."

patterns-established:
  - "Global ~/.config/opencode/opencode.json enables Productivity + GSD MCPs and disables aws-pricing, gcp-cost, coolify, and any wiki MCP."

requirements-completed:
  - OCMEM-01
  - OCMEM-02

duration: 18min
completed: 2026-12-16
---

# Phase 17 Plan 02: OpenCode V2 `mcp.servers` Migration & Context Wiring Summary

**Migrated `run_onchange_setup-opencode.sh.tmpl` to OpenCode V2 `mcp.servers.<name>`, deployed context-isolated `0600` `.opencode/opencode.jsonc` (`pool: false`) at `~/projects/work` and `~/projects/personal`, and wired `CloudStorage` symlink `OPENCODE_CONFIG` handling in `dot_zshrc.tmpl`.**

## Accomplishments
- Migrated `run_onchange_setup-opencode.sh.tmpl` from deprecated flat `mcp.<name>` (`delete config.mcp.servers;` + `enabled: true`) to V2 `config.mcp.servers.<name>`, deleting `config.agent: null`, migrating unmanaged legacy servers, forcing any wiki MCP `disabled: true`, enabling Productivity + GSD globally, and scoping `aws-pricing` + `gcp-cost` (`disabled: true`, `pool: false` globally; `disabled: false` in `work`) and `coolify` (`disabled: true`, `pool: false` globally; `disabled: false` in `personal`).
- Generated `0600` `.opencode/opencode.jsonc` at `~/projects/work` and `~/projects/personal` while explicitly skipping `CloudStorage`/`OneDrive` paths and `.git` repo roots.
- Updated `opencode()` in `dot_zshrc.tmpl` so launching inside symlinked `CloudStorage` paths (e.g. `~/projects/work/tasks`) injects `OPENCODE_CONFIG=<local-root>/.opencode/opencode.jsonc --standalone` without writing into `CloudStorage` or slowing Zsh startup.
- Created `tests/test_opencode_v2_contexts.sh` validating V2 schema compliance, permissions, MCP isolation, `CloudStorage`/git guards, real `opencode --standalone debug config` parsing, and `dot_zshrc.tmpl` symlink wrapper behavior.

## Verification
- `bash tests/test_opencode_v2_contexts.sh` — passed.
- `chezmoi apply` — deployed `~/.config/opencode/opencode.json`, `~/projects/work/.opencode/opencode.jsonc`, and `~/projects/personal/.opencode/opencode.jsonc` (`0600`); verified `~/projects/work/tasks/.opencode` does not exist.
- Live `opencode --standalone --print-logs --log-level warn debug config` from `~`, `~/projects/work`, and `~/projects/personal` emitted zero warnings/errors.
- `hyperfine -N --warmup 3 "zsh -i -c exit"` — mean `90.8 ms` (`<120ms` budget).
- `pre-commit run` passed all hooks.
