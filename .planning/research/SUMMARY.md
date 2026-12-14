# Project Research Summary

**Project:** Dotfiles — v3.0 Cross-Project Shared Memory (Work / Personal Isolation)
**Domain:** Local-first cross-project AI memory with strict physical isolation (`OpenCode v2` + `GSD` + `Chezmoi`)
**Researched:** 2026-12-14
**Confidence:** HIGH

## Executive Summary

Cross-project shared memory for coding agents fails in one of two predictable ways: either logical tags inside a single database silently leak work IP across personal boundaries, or an always-on turn-by-turn observer LLM bloats prompts, burns API tokens, and rots context. Experts solve this by pairing a **local-first, boundary-driven memory system** with **strict filesystem and process-level isolation**. Because `@opengsd/gsd-core` (`1.25.0`) already ships native `mempalace` capability wiring (`v1.7.0` via `gsd-mempalace-recall`, `gsd-mempalace-capture`, and `gsd-mempalace-curator`) alongside repo-local `graphify` AST graphs, the optimal stack is **MemPalace (`3.12.0`, unpinned via `uv tool install --python 3.14`)** running in `memory_mode: augment` as **two completely isolated physical palaces (`work` and `personal`)** with separate `MEMPALACE_CONFIG_DIR` roots—never a single `~/.mempalace/palace` filtered by `--wing`.

To wire this cleanly across macOS and Arch Linux without violating the `<120ms` Zsh startup budget (currently `~96ms`) or leaking employer/client identities into the public `dotfiles` GitHub repo, `chezmoi` must manage the *routing and provisioning layer* while keeping all memory databases outside the repository (`~/.local/share/opencode-memory/{work,personal}/`). Local `.chezmoi.toml.tmpl` prompts supply `work_project_dirs`, `personal_project_dirs`, and `work_git_domains` to generate a `0600` context manifest, fix stale `dot_gitconfig.tmpl` `includeIf` rules, migrate `run_onchange_setup-opencode.sh.tmpl` to OpenCode v2's `mcp.servers.<name>` schema, and deploy per-context-root `.opencode/opencode.jsonc` overrides (`pool: false`, global `mempalace` disabled) backed by a fail-closed `mempalace-ctx` / `mempalace` CLI shim.

The highest risks are **incomplete MemPalace path isolation** (parent-directory `tunnels.json`/`hallways.sqlite3` collisions, shared `known_entities.json`, or silent fallback to `~/.mempalace/knowledge_graph.sqlite3`), **OpenCode shared-daemon / concurrent-writer HNSW corruption** across simultaneous sessions and `gsd-mempalace-capture` CLI runs, **LLM endpoint cross-bleed** (work context hitting personal `GEMINI_API_KEY` or personal sessions hitting corporate `GOOGLE_CLOUD_PROJECT`), and **cold-start 30s MCP timeouts or Zscaler TLS failures** on HuggingFace model fetches. An explicit **ADR phase before implementation** must lock down canonical directory layout, single-writer vs proxy concurrency (`mempalace serve` hubs vs stdio proxy), tool surface (`mempalace-mcp` vs `mempalace-light-mcp` / `codemode` compatibility with GSD skills), and endpoint alignment policy, alongside closing the two remaining v2.0 cleanup items.

---

## Key Findings

### Recommended Stack

See [STACK.md](./STACK.md) for full version matrix, package internals, and rejected alternatives (`QMD`, `mcp-memory-service`, `basic-memory`).

**Core technologies:**
- **MemPalace (`mempalace`, latest unpinned `3.12.0` via `uv --python 3.14`):** Cross-project verbatim drawers, L0+L1 wake-up, embedded ChromaDB (`1.5.9`), and SQLite temporal KG (`valid_from` / `valid_to` / `supersede`) — chosen because GSD `1.25.0` already implements native `mempalace` capability skills (`v1.7.0`) and `3.12.0` fixes Apple Silicon Python 3.14 embedding crashes.
- **Graphify (`graphifyy`, latest unpinned `0.9.130` via `uv --python 3.14`):** Repo-local AST + community graph (`.planning/graphs/graph.json`) — kept active under `memory_mode: augment` for zero-cost code-structure context and offline fallback.
- **`uv` (`0.13.15`):** Isolated Python `3.14` tool runner — mandatory because `mise` `python = "latest"` (`3.15.3`) and rolling Arch Python break `onnxruntime` (`1.32.0`, max `cp314`) and `graphifyy` (`<3.15`), matching the repo's existing `markitdown-mcp` pattern while obeying the `always latest` package policy.
- **OpenCode v2 (`2.5.1`) + `@opencode-ai/plugin` (`1.19.6`):** Agent host providing directory-walk `.opencode/opencode.jsonc` overrides (`mcp.servers.<name>`, `pool: false`) and optional v2 server plugin hooks (`ctx.mcp.transform`, `ctx.session.hook("compaction")`).
- **Context Router & CLI Shim (`mempalace-ctx` + `~/.local/bin/mempalace`):** Repo-authored POSIX/Python wrapper enforcing canonical `realpath` + git remote validation and `--palace` / `MEMPALACE_CONFIG_DIR` injection for both OpenCode MCP and GSD Bash skill invocations.

### Expected Features

See [FEATURES.md](./FEATURES.md) for dependency graphs and competitor comparison.

**Must have (table stakes — v3.0 MVP):**
- **Physical `work` vs `personal` Store Isolation:** Separate palace directories, config dirs, and `0700` permissions outside `dotfiles` (`~/.mempalace/` unused/removed).
- **Deterministic Path + Remote Routing with Fail-Closed Guard:** Resolves `realpath(cwd)` and git remotes/email against local `.chezmoi.toml.tmpl` rules; refuses writes (exit 2, cleanly skipped by GSD `onError: skip`) on unmapped paths (`/tmp`, `~/Downloads`) or work/personal signal conflicts.
- **Chezmoi + OpenCode v2 Provisioning:** Cross-OS setup via `Brewfile`/`Pacfile`/`uv`, `run_onchange_setup-opencode.sh.tmpl` migrated to `mcp.servers`, and zero Zsh startup impact (`<120ms`).
- **GSD `augment` Lifecycle Integration + Bounded Wake-Up:** Phase-boundary capture/recall (`discuss`, `plan`, `wave`, `verify`, `ship`) keeping wake-up/recall under `~1,000` tokens while preserving `.planning/` as repo ground truth.

**Should have (competitive differentiators — v3.0 / v3.x):**
- **Temporal KG Supersession & Intra-Context Tunnels:** Invalidate obsolete decisions (`mempalace_kg_invalidate`) and enable `cross_project_tunnels` strictly inside each isolated store once >3 projects accumulate.
- **OpenCode v2 Ad-Hoc Session Plugin:** Captures non-GSD debugging/exploratory sessions via `ctx.session.hook("compaction")` and dynamically strips/switches MCP tools via `ctx.mcp.transform`.
- **Asymmetric Cross-Machine Sync & Markdown Export Audit:** Portable `mempalace export` auditing and decoupled sync (`personal` via private encrypted git/Syncthing; `work` local-only or work-approved encrypted storage).

**Defer (v3.x+ / Anti-Features):**
- **Defer:** Multi-harness hook parity (Claude Code/Codex), automated regex/entropy secret scrubbers on write, and AAAK entity dictionary tuning.
- **Never build (Anti-Features):** Single shared palace with `--wing` filtering, turn-by-turn background observer LLMs, storing memory DBs inside public `dotfiles`, `memory_mode: replace`, or `work` ↔ `personal` cross-tunnels.

### Architecture Approach

See [ARCHITECTURE.md](./ARCHITECTURE.md) for filesystem diagrams, data flows, and v2.0 carry-over details.

The architecture decouples **public configuration templates** (in `dotfiles`), **private machine-local routing data** (in `~/.config/chezmoi/chezmoi.toml` and `0600` `~/.config/opencode/memory-contexts.json`), and **physically air-gapped memory stores** (in `~/.local/share/opencode-memory/{work,personal}/`). Because OpenCode v2 runs a shared background service (`opencode service`), shell-level `opencode()` env-var exports leak the first session's directory into subsequent tabs; instead, OpenCode's directory-walk `.opencode/opencode.jsonc` placed at context parent roots (`~/projects/<work-org>/`, `~/projects/software/` — outside every `.git` working tree) selects the scoped MCP server per workspace with `pool: false` and `mempalace` disabled globally.

**Major components:**
1. **Chezmoi Context Manifest & Templates:** Captures `work_project_dirs`, `personal_project_dirs`, and `work_git_domains` in `.chezmoi.toml.tmpl`; updates `dot_gitconfig.tmpl` `includeIf` rules; generates V2 `~/.config/opencode/opencode.json` and root `.opencode/opencode.jsonc` files; scopes work-only cloud MCPs (`gcp-cost`, `aws-pricing`) out of personal roots.
2. **Fail-Closed Router & CLI Shim (`mempalace-ctx`, `~/.local/bin/mempalace`):** Resolves `realpath` (handling symlinks like `~/projects/tasks` → CloudStorage) and cross-checks `git remote` / `user.email`, blocking any mismatch before launching `mempalace-mcp` or CLI subcommands.
3. **Air-Gapped Physical Stores (`work/` and `personal/`):** Separate parent trees containing `palace/`, `config.json`, `identity.txt`, `tunnels.json`, `hallways.sqlite3`, and `knowledge_graph.sqlite3`.
4. **GSD & Graphify Integration:** `gsd-mempalace-*` skills consume the active context store for cross-project decisions/problems while `.planning/graphs/` remains repo-local.

### Critical Pitfalls

See [PITFALLS.md](./PITFALLS.md) for all 11 pitfalls, recovery runbooks, and verification checklists.

1. **Incomplete MemPalace Path Isolation (Issue #2710 / v3.12 KG fallback):** Passing only `--palace` or placing `work` and `personal` under one parent folder shares `tunnels.json`, `hallways.sqlite3`, `known_entities.json`, or falls back to `~/.mempalace/knowledge_graph.sqlite3`. **Avoid by:** Isolating **both** `MEMPALACE_CONFIG_DIR` and `palace_path` in non-sibling directories (`.../work/palace` + `MEMPALACE_CONFIG_DIR=.../work`), always passing `--palace`, and removing `~/.mempalace/`.
2. **Concurrent Writers Corrupting ChromaDB HNSW & FTS5:** Multiple OpenCode sessions/worktrees plus `gsd-mempalace-capture` CLI fallbacks (`mempalace mine`) corrupt `link_lists.bin` and `chroma.sqlite3`. **Avoid by:** Enforcing a single-writer topology per context (`mempalace serve` HTTP hub on `127.0.0.1` with bearer auth or verified proxy serialization) locked in the ADR.
3. **`run_onchange_setup-opencode.sh.tmpl` Clobbering V2 Config & GSD Files:** The script currently strips `config.mcp.servers` (breaking V2 overrides) and `rm -rf`s `$OC_CONFIG/gsd-*` and `~/.agents/skills/gsd-*`, while `.chezmoiignore` hides `opencode.json` from `chezmoi diff`. **Avoid by:** Migrating the script to `mcp.servers.<name>`, keeping custom scripts in `~/.local/bin/` or `~/.config/opencode/scripts/`, and adding an idempotency smoke check.
4. **Cross-Context Prompt Exfiltration & Session Transcript Bleed:** Global `GEMINI_API_KEY` and `GOOGLE_CLOUD_PROJECT` in `dot_zshrc.tmpl` can send work memory to personal API keys or personal queries to corporate Vertex, while `~/.local/share/opencode/opencode.db` is global across directories. **Avoid by:** Defining an explicit LLM endpoint boundary policy in the ADR and documenting `opencode.db` (plus optional `XDG_DATA_HOME` wrapper split).
5. **Cold-Start 30s MCP Timeout, Zscaler TLS & Python 3.15 Breakage:** Runtime HuggingFace downloads fail behind Zscaler or exceed OpenCode's 30s startup timeout; unpinned Python 3.15 lacks `onnxruntime` wheels. **Avoid by:** Installing via `uv tool install --python 3.14`, pre-warming embedding models during `chezmoi apply`, setting `HF_HUB_OFFLINE=1` + `timeout.startup: 60000`, and running an `import chromadb, onnxruntime` smoke test in `update()`.

---

## Implications for Roadmap

Based on combined research and `PROJECT.md`'s mandate to produce an ADR before implementation and close v2.0 follow-ups, suggested 6-phase roadmap:

### Phase 1: v2.0 Hygiene & Requirements Reconciliation
**Rationale:** Clear trivial carry-over debt and establish clean `REQUIREMENTS.md` traceability before introducing v3.0 `MEM-*` / `ISO-*` requirements.
**Delivers:** Linux-scoped `OFFICECLI_SKIP_UPDATE=1` in `dot_zshrc.tmpl` and `profile.linux.ps1.tmpl` (removed from global `Microsoft.PowerShell_profile.ps1.tmpl`, kept in `run_onchange_hydrate_office.sh.tmpl`); reconciled `.planning/REQUIREMENTS.md` (moving v2.0 items including `BREW-01` to `## Validated`).
**Addresses:** `PROJECT.md` v2.0 cleanup requirement; `ARCHITECTURE.md` v2.0 carry-over items.
**Avoids:** Traceability drift carrying into v3.0 requirement IDs.

### Phase 2: Architecture Decision Record (ADR) & Boundary Design
**Rationale:** `PROJECT.md` explicitly requires an ADR before implementation, and PITFALLS/STACK surfaced 5 architectural choices that cannot be safely patched mid-wiring.
**Delivers:** Formal ADR locking: (1) canonical non-sibling store/config paths (`~/.local/share/opencode-memory/{work,personal}/`), (2) single-writer concurrency model (`mempalace serve` hubs vs stdio proxy + flock), (3) MCP tool surface (`mempalace-light-mcp` / OpenCode `codemode` vs 47-tool `mempalace-mcp` compatibility with GSD skills), (4) LLM endpoint isolation (`GEMINI_API_KEY` vs `GOOGLE_CLOUD_PROJECT`/LiteLLM) & `opencode.db` scope, and (5) sync/backup boundary (`personal` vs `work`, never live WAL in cloud drives).
**Addresses:** Architectural Research & Review (`PROJECT.md`), Physical Isolation & Sync Policy (`FEATURES.md`).
**Avoids:** Pitfalls 1, 2, 4, 7, and 10 (wing-only isolation, parent-dir state leaks, HNSW corruption, cloud-sync DB corruption, endpoint exfiltration).

### Phase 3: Core Physical Isolation, Context Router & Git/Ignore Hardening
**Rationale:** Routing, fail-closed guards, and `.gitignore`/pre-commit protections must exist *before* any OpenCode session or GSD hook creates or writes to a palace.
**Delivers:** `.chezmoi.toml.tmpl` local prompts (`work_project_dirs`, `personal_project_dirs`, `work_git_domains`), `memory-contexts.json.tmpl` (`0600`), fixed `dot_gitconfig.tmpl` dynamic `includeIf` rules, `~/.local/bin/mempalace-ctx` + `~/.local/bin/mempalace` CLI shim with `realpath` + git remote/email cross-checking and fail-closed exit 2, initialized `0700` `work/` and `personal/` stores, and `.gitignore` / `~/.gitignore_global` / pre-commit guards excluding `.mempalace*`, `.planning/.mempalace-stage/`, `MEMORY-RECALL.md`, and `*.sqlite3*`.
**Uses:** `mempalace` (`3.12.0`), POSIX/Python CLI shim, Chezmoi templates.
**Avoids:** Pitfalls 2, 6, and 7 (incomplete path isolation, symlink/worktree fail-open mismatches, accidental public `dotfiles` commits).

### Phase 4: Chezmoi Provisioning, OpenCode v2 & GSD Lifecycle Wiring
**Rationale:** With stores and fail-closed routing tested independently, wire package installation, OpenCode v2 config generation, cloud MCP scoping, and GSD hooks.
**Delivers:** `uv tool install --python 3.14 mempalace` & `graphifyy` in `run_onchange_install-packages.sh.tmpl` (plus `update()` import smoke test + Zscaler-safe model pre-warming with `HF_HUB_OFFLINE=1`); `run_onchange_setup-opencode.sh.tmpl` migrated to OpenCode v2 `mcp.servers.<name>`, disabling `mempalace` globally and generating per-root `.opencode/opencode.jsonc` (`pool: false`, `timeout.startup: 60000`, work-only `gcp-cost`/`aws-pricing`, scoped document MCP roots); verified GSD `augment` mode wiring (`gsd-mempalace-recall`, `gsd-mempalace-capture`, `gsd-mempalace-curator` with provenance & `valid_from` citations).
**Uses:** `uv`, OpenCode v2 config hierarchy, `@opengsd/gsd-core` `v1.7.0` `mempalace` capability.
**Avoids:** Pitfalls 3, 5, 8, 9, and 11 (dual-spawn/pooling leaks, `setup-opencode` clobbering, Python 3.15 wheel breakage, 30s timeout/Zscaler TLS failure, 47-tool bloat & stale KG).

### Phase 5: End-to-End Verification, Negative Leak Audit & Documentation Parity
**Rationale:** Memory isolation cannot be assumed from config inspection; negative canary tests, concurrency stress tests, shell benchmarks, and `PROJECT.md`-mandated doc updates close the v3.0 MVP cleanly.
**Delivers:** Automated & manual verification suite from PITFALLS "Looks Done But Isn't" checklist (work↔personal canary leak test across search/KG/tunnels/recall, `/tmp` & symlink fail-closed test, multi-session + `mempalace mine` concurrency check, `hyperfine` `<120ms` Zsh check, `chezmoi apply` x2 idempotency on macOS & Arch Linux, `lsof` `127.0.0.1` bind check) + updated `README.md` / `docs/` (`PROJECT.md` Documentation Parity decision).
**Avoids:** Silent `onError: skip` degradation, hidden Zsh regressions, and documentation drift.

### Phase 6: Ad-Hoc Session Plugin, Intra-Context Tunnels & Asymmetric Sync (v3.x / Post-MVP)
**Rationale:** Defer high-complexity OpenCode server plugin hooks and cross-machine sync until GSD boundary capture/recall is battle-tested across multiple phases and stores hold >3 projects.
**Delivers:** Optional `@opencode-ai/plugin` server plugin (`ctx.session.hook("compaction")`, `ctx.mcp.transform`, `ctx.session.instructions.entry`) for non-GSD sessions; curated `cross_project_tunnels` and automated curator invalidation; decoupled `personal` cross-machine sync (`mempalace export` / private encrypted repo) while keeping `work` local-only or work-approved.
**Addresses:** FEATURES.md v1.x differentiators.

### Phase Ordering Rationale

- **Hygiene & ADR first (Phases 1–2):** Prevents encoding wrong paths, wrong OpenCode config schemas (`mcp.<name>` vs `mcp.servers.<name>`), or unsafe sync/concurrency assumptions into templates.
- **Router & Isolation before OpenCode/GSD wiring (Phase 3 → Phase 4):** Guarantees `mempalace-ctx`, `.gitignore` guards, and separate `MEMPALACE_CONFIG_DIR` / `palace_path` directories reject bad inputs before any live agent session or GSD hook can write to disk.
- **Verification before v3.x enhancements (Phase 5 → Phase 6):** Validates core isolation, `<120ms` shell performance, and cross-OS reliability before adding complex TypeScript OpenCode plugin hooks or multi-machine sync.

### Research Flags

Phases likely needing deeper research/prototyping during planning (`/gsd-plan-phase --research-phase <N>`):
- **Phase 2 (ADR):** Verify exact interaction between `mempalace-light-mcp` (3 tools) vs `mempalace-mcp` (47 tools) vs OpenCode `codemode` against `@opengsd/gsd-core`'s hardcoded tool names (`mempalace_search`, `mempalace_add_drawer`, `mempalace_kg_*`), and test `mempalace serve` hub discovery + bearer auth vs stdio proxy lock behavior on `3.12.0`.
- **Phase 4 (Chezmoi/OpenCode Wiring):** Verify live OpenCode `v2.5.1` directory-walk merge semantics (`opencode debug config`) after migrating `run_onchange_setup-opencode.sh.tmpl` from `config.mcp.<name>` to `mcp.servers.<name>`, plus exact `gsd-core` skill deployment paths on OpenCode vs `~/.claude/skills/`.
- **Phase 6 (v3.x Plugin & Sync):** OpenCode server plugin `ctx.mcp.transform` / `ctx.session.hook("compaction")` API stability and `mempalace export`/rebuild fidelity for cross-machine sync.

Phases with standard, well-documented patterns (skip `--research-phase`):
- **Phase 1 (v2.0 Cleanup):** Exact line targets and edits already identified in `ARCHITECTURE.md`.
- **Phase 3 (Core Isolation & Git/Ignore Hardening):** Standard POSIX `realpath` + git remote checks, `.chezmoi.toml.tmpl` prompts, and `.gitignore` rules.
- **Phase 5 (Verification & Docs):** Concrete test matrix and checklist already specified in `PITFALLS.md`.

---

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Directly verified against PyPI (`mempalace 3.12.0`, `chromadb 1.5.9`, `onnxruntime 1.32.0`, `graphifyy 0.9.130`), upstream MemPalace `paths.py`/`_guards.py`, OpenCode `v2.5.1`, and local GSD `1.25.0` files. |
| Features | HIGH | Grounded in local `gsd-mempalace-*` skills, `capability-registry.cjs`, `dot_gitconfig.tmpl`, and OpenCode v2 config/plugin docs. |
| Architecture | HIGH | Verified against actual repo templates (`run_onchange_setup-opencode.sh.tmpl`, `.chezmoiignore`, `dot_zshrc.tmpl`) and `opencode debug paths/config`. |
| Pitfalls | HIGH | Backed by 2026 upstream MemPalace/OpenCode issues (#2710, #1220, #1581, #1799, #51003, #53028), TribalScale concurrency analysis, and repo audit. |

**Overall confidence:** HIGH

### Gaps to Address

- **GSD Tool Names vs `mempalace-light-mcp` / `codemode`:** Verify in Phase 2 whether `@opengsd/gsd-core` skills (`gsd-mempalace-capture`, `gsd-mempalace-recall`, `gsd-mempalace-curator`) work if `mempalace-light-mcp` (3 generic tools) or OpenCode `codemode` hides the 47 explicit `mempalace_*` tool names.
- **Canonical Store Layout Naming Reconciliation:** `STACK.md` (`~/.local/share/memory/{work,personal}/{palace,config}`), `ARCHITECTURE.md` (`~/.local/share/opencode-memory/{work,personal}/palace` + `config.json`), and `PITFALLS.md` (`~/.config/mempalace-{work,personal}` + `~/.local/share/mempalace-{work,personal}/palace`) use slightly different folder names. All three satisfy the critical invariant (non-sibling palace parents + isolated `MEMPALACE_CONFIG_DIR`), but Phase 2 ADR must pick **one** canonical layout.
- **`gsd-mempalace-*` Skill Location & Drift:** `PITFALLS.md` notes `gsd-mempalace-capture`/`recall` live in `~/.claude/skills/` while `run_onchange_setup-opencode.sh.tmpl` wipes `$OC_CONFIG/gsd-*` and `~/.agents/skills/gsd-*`, and `SKILL.md` references `memory_mode` variants (`augment | kg_backend | replace`) not all uniformly implemented. Verify OpenCode skill discovery paths in Phase 4.
- **LLM Endpoint Policy & `opencode.db` Scope:** Confirm user preference in Phase 2 ADR on whether `work` sessions should unset personal `GEMINI_API_KEY` (routing strictly to corporate LiteLLM/Vertex) and whether `XDG_DATA_HOME` splitting for `opencode.db` transcripts is desired now or deferred.
- **Windows Host Parity (Carry-over):** `PROJECT.md` notes Phase 2 Windows toolchain verification remains `human_needed`; Windows support for `mempalace` routing (PowerShell wrapper) should degrade gracefully via `onError: skip` until verified on a Windows host.

---

## Sources

### Primary (HIGH confidence)
- Local repository & runtime: `.planning/PROJECT.md`, `.planning/REQUIREMENTS.md`, `.planning/v2.0-MILESTONE-AUDIT.md`, `.chezmoi.toml.tmpl`, `.chezmoiignore`, `.gitignore`, `dot_gitconfig.tmpl`, `dot_zshrc.tmpl`, `run_onchange_setup-opencode.sh.tmpl`, `private_dot_config/powershell/{Microsoft.PowerShell_profile.ps1.tmpl,profile.linux.ps1.tmpl}`, `~/.claude/gsd-core/bin/lib/capability-registry.cjs`, `~/.claude/skills/gsd-mempalace-{capture,recall}/SKILL.md`, `~/.claude/agents/gsd-mempalace-curator.md`, `opencode debug paths`, `opencode debug config`
- PyPI & AUR metadata (verified 2026-12-14): `mempalace 3.12.0`, `chromadb 1.5.9`, `onnxruntime 1.32.0`, `tokenizers 0.23.3`, `graphifyy 0.9.130`, `mcp-memory-service 13.3.0`, `basic-memory 1.1.0`
- MemPalace upstream source & docs: `mempalace/paths.py`, `config.py`, `mcp_proxy.py`, `mcp_server/{__init__,_guards,_session}.py`, CLI & Configuration guides, `lightweight-mcp.md`
- OpenCode v2 official docs: `https://opencode.ai/docs/config/`, `https://opencode.ai/docs/mcp-servers/`, `https://opencode.ai/docs/plugins/`, `https://opencode.ai/docs/build/plugins/server`, `https://opencode.ai/docs/instructions`

### Secondary (MEDIUM confidence)
- Upstream MemPalace GitHub issues & discussions (2026): #444, #1010, #1220, #1497, #1581, #1646, #1799, #1818, #2710, PR #148
- Upstream OpenCode GitHub issues & PRs (2026): #51003, #53028, #54050, #63964, PR #65625
- TribalScale (2026-04-17): SQLite & ChromaDB concurrency post-mortem in MemPalace
- Architecture & comparison analyses: `@tobilu/qmd 2.9.0`, `mempalace-ai-memory-system` (L0–L3/AAAK/KG), `ai-agent-memory-tools-compared`

---
*Research completed: 2026-12-14*
*Ready for roadmap: yes*
