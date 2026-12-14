# Feature Research

**Domain:** Cross-Project Shared Memory for AI Coding Agents (Work / Personal Physical Isolation on OpenCode v2 + GSD + Chezmoi)
**Researched:** 2026-12-14
**Confidence:** HIGH

## Feature Landscape

### Table Stakes (Users Expect These)

Features users assume exist. Missing these means the system either leaks sensitive data across boundaries or degrades agent quality.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| **Physical Store Isolation (`work` vs `personal`)** | Work IP, client names, credentials, and internal architectures must never share a SQLite/vector DB, backup, or sync target with personal projects. Logical tags (`wing`) alone fail if FTS5, semantic search, or `mempalace_find_tunnels` queries across wings or exports the whole DB. | MEDIUM | MemPalace supports `--palace <path>` / `MEMPALACE_PALACE_PATH` (and distinct `config.json` / `identity.txt` / vector collections). Needs two physically separate directories (e.g., `~/.local/share/memory/work/` and `~/.local/share/memory/personal/`), never a single `~/.mempalace/palace`. |
| **Deterministic Path-Based Context Routing** | A solo dev switching between `~/projects/work/*` and `~/projects/software/*` (or personal dirs) cannot manually toggle flags every session; forgetting once causes cross-contamination. | LOW | Mirrors the existing `dot_gitconfig.tmpl` `[includeIf "gitdir:~/projects/work/"]` pattern. Can be enforced via directory-scoped `opencode.jsonc` / OpenCode v2 server plugin inspecting `ctx.location.project.canonical` + `ctx.mcp.transform` / env routing, with fail-closed default when outside known trees. |
| **Fail-Closed / Unmapped Directory Guard** | Opening OpenCode in `/tmp`, `~/Downloads`, or an unclassified directory must not silently write memories into `work` or leak `work` memories into an unclassified session. | LOW | Either route unknown paths to read-only/disabled memory or prompt/default strictly to `personal` (never `work`), blocking cross-context reads. |
| **Bounded Wake-Up Context Budget (Token Hygiene)** | Dumping flat markdown memory into `AGENTS.md` / `CLAUDE.md` bloats the system prompt (>200 lines degrades instruction adherence) and wastes input tokens on every turn. | LOW | MemPalace L0+L1 wake-up (~170–900 tokens) or OpenCode `ctx.session.instructions.entry` keyed blocks keep startup small, with L2/L3 deep retrieval strictly on-demand via MCP/CLI. |
| **Graceful Degradation (`onError: skip`)** | Memory tooling (Python/Chroma/embedding model/MCP server) is secondary infrastructure; if unavailable, slow, or corrupted, coding and GSD workflows must never block. | LOW | Matches existing GSD `mempalace` capability contract (`onError: skip`, falling back to per-repo `.planning/graphs/` and `STATE.md`). Crucial across macOS and headless/Arch machines. |
| **Idempotent, Deduplicated Capture** | Re-running `/gsd-plan-phase`, `/gsd-verify-work`, or `chezmoi apply` must not append duplicate memories, duplicate KG triples, or bloat the vector store. | MEDIUM | Already designed into `gsd-mempalace-capture` (`mempalace_check_duplicate` + stable `.planning/.mempalace-stage/<room>/<phase-id>/` paths) and `gsd-mempalace-curator` (natural key checks on KG triples + diary entries). |
| **Cross-Platform Dotfiles Provisioning (`chezmoi`)** | Setup must work identically on macOS and Arch Linux/CachyOS (and degrade cleanly on Windows) with zero hardcoded secrets and zero impact on Zsh startup (<120ms budget, currently ~96ms). | MEDIUM | Wired via `run_onchange_setup-opencode.sh.tmpl`, `Brewfile` / `Pacfile`, and `.chezmoi.toml.tmpl` variables (e.g., `work_root` / `personal_root` path config, never memory contents in the public dotfiles repo). |
| **Clear Separation of Rules vs Memory vs Per-Repo State** | Mixing team/repo coding rules (`AGENTS.md`), repo-local execution state (`.planning/STATE.md`, `.planning/threads/`), AST structure (`.planning/graphs/`), and cross-project memory causes drift and stale overrides. | LOW | Keep `AGENTS.md` for static rules, `.planning/` for repo-scoped GSD execution/threads, and the external isolated memory store strictly for cross-session/cross-project recall. |

### Differentiators (Competitive Advantage)

Features that turn a basic memory MCP into a coherent, high-signal multi-project system tailored to OpenCode v2 + GSD.

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| **Boundary-Driven GSD Lifecycle Hooks (instead of noisy turn-by-turn capture)** | GSD already structures work into high-signal boundaries (`discuss:pre/post`, `plan:pre/post`, `execute:wave:post`, `verify:post`, `ship:post`). Capturing `CONTEXT.md`, `PLAN.md`, `SUMMARY.md`, `LEARNINGS.md`, and confirmed problem→fix pairs yields clean, curated memory without LLM observer costs on every chat message. | MEDIUM | Uses GSD's existing `mempalace` capability (`gsd-mempalace-recall`, `gsd-mempalace-capture`, `gsd-mempalace-curator`) plus `gsd-extract-learnings`, adapted so each repo's GSD calls resolve to the isolated context store. |
| **Temporal Knowledge Graph with Supersession (`valid_from` / `valid_to`)** | Prevents stale-fact poisoning ("we still use Colima" after switching to Kiri; "we use Gemini CLI" after removing it). Superseded facts are invalidated with `valid_to` rather than deleted, preserving decision history. | MEDIUM | Supported natively by MemPalace's SQLite KG (`mempalace_kg_add`, `mempalace_kg_invalidate`, `mempalace_kg_query`, `mempalace_kg_timeline`) and mirrored by `gsd-mempalace-curator`. |
| **Same-Context Cross-Project Tunnels (Strictly Scoped)** | Lets lessons learned in one personal repo (e.g., OpenCode v2 plugin shape in `dotfiles`) surface in another personal repo, or shared infra patterns surface across work microservices — *without* ever bridging `work` and `personal`. | LOW | Physical palace separation guarantees `mempalace_find_tunnels` / `mempalace_create_tunnel` can be enabled (`mempalace.cross_project_tunnels: true`) safely inside each isolated palace with zero cross-boundary risk. |
| **OpenCode v2 Plugin Integration for Ad-Hoc (Non-GSD) Sessions** | Not every OpenCode session runs inside a GSD phase (quick debugging, one-off scripts, `/gsd-fast`). An OpenCode v2 server plugin can dynamically inject context-appropriate MCP config (`ctx.mcp.transform`), attach concise `<context>` entries (`ctx.session.instructions.entry`), and flush pre-compaction context via `ctx.session.hook("compaction")`. | HIGH | OpenCode v2 exposes `ctx.location.project.canonical`, `ctx.session.hook("prompt" | "context" | "compaction")`, `ctx.tool.hook("execute.after")`, and `ctx.mcp.transform`—bridging the gap noted in GSD's `mempalace.auto_capture_hooks` ("Reserved / not yet implemented" for Claude Code). |
| **Human-Readable / Inspectable Markdown Export & Audit** | Opaque SQLite/Chroma vectors are hard to trust or debug when checking for accidental secret/work leakage. Exporting or storing curated markdown alongside vectors lets the developer `grep`, review, and edit memories directly. | LOW | MemPalace provides `mempalace export <dir>` (markdown tree per wing/room); alternatively, markdown-first stores (`basic-memory` / wiki pattern) make human audit trivial. |
| **Cross-Machine Sync with Asymmetric Security** | Personal memory can sync between macOS and Arch Linux (e.g., private encrypted git repo or Syncthing), while work memory can stay local-only or sync exclusively via company-approved storage—configured independently per context. | MEDIUM | Physical directory split makes sync policy decoupled: personal store path can live in a private repo/sync folder; work store stays excluded or on a work-only encrypted volume. |
| **Verbatim Storage + Optional Compressed Index (AAAK / Summaries)** | Storing lossy AI summaries as the only record loses exact error codes, CLI flags, and file paths. Keeping verbatim drawers alongside a compact wake-up index preserves both token efficiency and exact recall. | LOW | Aligns with `gsd-mempalace-capture` anti-pattern #2 ("DO NOT write lossy summaries -- store the verbatim artifact text") while using L0/L1 wake-up for startup. |

### Anti-Features (Commonly Requested, Often Problematic)

Features that sound attractive in theory but introduce leakage, noise, cost, or operational fragility in this setup.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| **Single Shared Palace / DB with Logical `work` vs `personal` Tags** | "Simpler to manage one MCP server and filter with `--wing` or metadata." | One forgotten filter, an unscoped semantic search, `mempalace_find_tunnels`, an FTS5/vector repair, or a backup/sync immediately leaks work IP into personal storage or vice versa. | Two physically separate data directories (and distinct MCP server instances / `--palace` paths), isolated at the filesystem and process level. |
| **Unconditional Every-Turn Background Observer LLM (`claude-mem` style)** | "Zero-effort automatic capture of every thought and tool call." | Burns tokens/API cost on every turn (doubling LiteLLM/Vertex spend), fills memory with transient debugging noise ("tried flag X, typo"), and risks capturing secrets pasted in terminal output before redaction. | Capture at structured GSD phase boundaries (`discuss:post`, `verify:post`, `ship:post`), OpenCode `compaction` hooks, or explicit `/gsd-capture` / `/gsd-mempalace-capture`. |
| **Auto-Injecting All Semantic Search Results into Every Prompt** | "Agent always knows everything automatically." | Pollutes context window with loosely related chunks from other projects, causes distraction/hallucination ("context rot"), and breaks prompt-cache prefix stability (hurting LiteLLM cache hits). | Inject only a tiny, stable L0/L1 identity/index (~170–500 tokens) or project-scoped recall at `discuss:pre`/`plan:pre`, and expose L2/L3 search as an explicit MCP tool. |
| **Storing Memory Files Inside the Public `dotfiles` Git Repo** | "Chezmoi already syncs dotfiles across macOS and Arch!" | `dotfiles` is a repository of configuration, not personal/work knowledge; committing memories there bloats git history and risks leaking work details or personal notes publicly. | Let `chezmoi` provision the *wiring* (MCP config, OpenCode plugin, GSD config templates, isolated directory paths), while memory data lives outside the dotfiles repo in dedicated XDG/local data paths. |
| **Mandatory Cloud / Hosted Memory SaaS (Mem0 Cloud, Beacon Cloud, Zep Cloud)** | "Easy multi-device sync out of the box." | Sends proprietary work code/decisions and personal data to third-party servers, violates strict OSS/local-first preference, introduces vendor lock-in and subscriptions, and fails offline. | Local-first embedded storage (SQLite/Chroma/Markdown) with user-controlled sync (private git/Syncthing) per context. |
| **Replacing `.planning/` Per-Repo Artifacts (`memory_mode: replace`)** | "One unified database instead of files in `.planning/`." | Breaks repo-self-contained GSD workflows, makes git history of project decisions unreadable without the local palace DB, and fails when working on a fresh machine or teammate checkout. | Keep `memory_mode: augment` (or `kg_backend` with `.planning/graphs/` retained): repo `.planning/` remains source of truth for that repo; shared memory augments cross-project recall. |
| **Cross-Context "Opt-In Bridge" (`work` ↔ `personal` Tunneling)** | "Sometimes I want to remember a generic Python trick I learned at work." | Creates a leaky abstraction and requires semantic DLP/sanitization to avoid pulling proprietary context into personal prompts. | Keep strict physical air-gap; if a generic pattern is worth keeping personally, extract it manually as an anonymized dotfile/skill in `dotfiles`. |
| **Running Memory Server Init / Python Imports in `.zshrc`** | "Export memory env vars or warm up daemon on every shell launch." | Directly violates the <120ms Zsh startup budget (Python + Chroma/ONNX imports take hundreds of ms to seconds). | Launch memory MCP lazily on-demand via OpenCode (`mcp` local command) or systemd/launchd background service if ever daemonized. |

## Feature Dependencies

```
[Physical Store Isolation (work/ vs personal/)]
    └──requires──> [Path-Based Context Routing (gitdir / canonical project root)]
                       └──requires──> [Fail-Closed Unmapped Directory Guard]

[OpenCode v2 Context-Aware MCP / Plugin Wiring]
    └──requires──> [Physical Store Isolation]
    └──requires──> [Chezmoi Dynamic Config Synthesis (run_onchange_setup-opencode.sh.tmpl)]

[GSD Boundary Recall & Capture (mempalace-* skills + curator)]
    └──requires──> [OpenCode v2 Context-Aware MCP / Plugin Wiring]
    └──requires──> [Idempotent Deduplication & Provenance]
    └──enhances──> [Bounded Wake-Up Context Budget]

[Same-Context Cross-Project Tunnels]
    └──requires──> [Physical Store Isolation]
    └──requires──> [Temporal KG with Supersession]

[OpenCode Compaction Hook Capture (Ad-hoc Sessions)]
    └──requires──> [OpenCode v2 Context-Aware MCP / Plugin Wiring]
    └──enhances──> [Boundary-Driven GSD Lifecycle Hooks]

[Single Shared DB with Wing Filter] ──conflicts──> [Physical Store Isolation]
[Every-Turn Observer LLM] ──conflicts──> [Bounded Context Budget & Cost Control]
[Memory Data in Dotfiles Repo] ──conflicts──> [Physical Store Isolation]
```

### Dependency Notes

- **Physical Store Isolation requires Path-Based Context Routing:** Two separate stores only guarantee isolation if every OpenCode session and GSD CLI invocation deterministically resolves the right store from the working directory (`~/projects/work/` vs personal project roots), with a fail-closed guard for unmapped paths.
- **Same-Context Tunnels require Physical Store Isolation:** Enabling `cross_project_tunnels` before physical isolation is enforced risks linking a work wing to a personal wing in the same database.
- **OpenCode v2 Plugin Wiring requires Chezmoi Synthesis:** Because `opencode.json` is dynamically generated by `run_onchange_setup-opencode.sh.tmpl` (and excluded from static dotfiles tracking per `.opencode/skills/spike-findings-dotfiles/references/opencode-gsd.md`), memory MCP servers and plugins must be registered through that template and `.chezmoi.toml.tmpl` path variables.
- **Compaction Hook Capture enhances GSD Boundary Hooks:** GSD's `mempalace.auto_capture_hooks` is currently unimplemented (`hooks: []`) and targets Claude Code (`Stop`/`PreCompact`). An OpenCode v2 plugin using `ctx.session.hook("compaction")` fills this gap specifically for ad-hoc, non-GSD OpenCode sessions without adding noisy per-turn capture.

## MVP Definition

### Launch With (v1)

Minimum viable feature set to deliver safe, cross-project shared memory without bloat or data leakage.

- [ ] **Physical `work` and `personal` Store Directories** — Two isolated local data paths (e.g., via `--palace` / `MEMPALACE_PALACE_PATH` or equivalent backend dirs), initialized outside `dotfiles`.
- [ ] **Deterministic Context Router + Fail-Closed Guard** — Maps project root (matching `gitdir:~/projects/work/` vs personal roots) to the corresponding isolated store; blocks cross-context access and defaults safely on unmapped directories.
- [ ] **Chezmoi + OpenCode v2 MCP Provisioning** — Updates `.chezmoi.toml.tmpl`, `Brewfile`/`Pacfile`, and `run_onchange_setup-opencode.sh.tmpl` to register context-isolated MCP access and permissions cleanly across macOS and Arch Linux.
- [ ] **GSD `augment` Mode Integration** — Wires `gsd-mempalace-recall` (`discuss:pre`, `plan:pre`), `gsd-mempalace-capture` (`discuss:post`, `plan:post`, `verify:post`, `execute:wave:post`), and `gsd-mempalace-curator` (`ship:post`) to target the routed store with `onError: skip` and `memory_mode: augment`.
- [ ] **Token-Bounded Wake-Up + Explicit Search** — Keeps startup/plan injection under ~1,000 tokens (L0/L1 + distilled `MEMORY-RECALL.md`) and uses MCP/CLI search on demand.

### Add After Validation (v1.x)

Features to layer in once isolated GSD capture/recall works reliably across several phases.

- [ ] **OpenCode v2 Pre-Compaction & Session Plugin** — Triggered by noticing valuable ad-hoc debugging sessions outside GSD workflows getting lost on compaction or exit; uses `ctx.session.hook("compaction")` and `ctx.mcp.transform` for dynamic context switching in long-lived OpenCode servers.
- [ ] **Same-Context Cross-Project Tunnels & Temporal KG Curation** — Triggered once each isolated store holds >3 projects; enables `mirror_kg` and `cross_project_tunnels` within each isolated palace, with `mempalace_kg_invalidate` on superseded decisions.
- [ ] **Per-Context Sync & Export Auditing** — Triggered when moving regularly between macOS and Arch hosts; sets up independent sync for `personal` (e.g., private repo/Syncthing) while keeping `work` local-only or on work-approved sync, plus periodic `export` markdown checks.

### Future Consideration (v2+)

Features to defer until core memory hygiene and isolation are battle-tested.

- [ ] **Multi-Harness Parity (Codex / Claude Code / Gemini)** — Extending the same isolated store routing to other CLI harnesses via `mempalace hook` / wrapper scripts if used alongside OpenCode.
- [ ] **Automated Secret Redaction Filter on Write** — Adding a regex/entropy scrubber before any drawer/fact persists to disk, as defense-in-depth against accidental key pasting.
- [ ] **AAAK Compression Tuning & Custom Entity Dictionaries** — Configuring per-context `entities.json` / `people_map` if L1 wake-up summaries hit token pressure at scale (>50 projects).

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| Physical `work` vs `personal` Store Isolation | HIGH | LOW | P1 |
| Deterministic Path-Based Context Routing + Fail-Closed Guard | HIGH | MEDIUM | P1 |
| Chezmoi + OpenCode v2 MCP Wiring (`run_onchange_setup-opencode.sh.tmpl`) | HIGH | MEDIUM | P1 |
| GSD Boundary Capture/Recall (`augment` mode, `onError: skip`) | HIGH | LOW | P1 |
| Bounded Wake-Up Token Budget (<1k tokens) | HIGH | LOW | P1 |
| OpenCode v2 Compaction Hook & Dynamic MCP Routing Plugin | MEDIUM | HIGH | P2 |
| Temporal KG Supersession & Same-Context Cross-Project Tunnels | MEDIUM | LOW | P2 |
| Independent `personal` Cross-Machine Sync + Markdown Export Audit | MEDIUM | MEDIUM | P2 |
| Secret Redaction Scrubber on Capture | MEDIUM | MEDIUM | P3 |
| Multi-Harness Hook Parity | LOW | MEDIUM | P3 |

**Priority key:**
- P1: Must have for launch
- P2: Should have, add after core validation
- P3: Nice to have, future consideration

## Competitor Feature Analysis

| Feature | `AGENTS.md` / `CLAUDE.md` + Native Auto Memory | `claude-mem` / `Beacon` | Upstream GSD + MemPalace (Single Palace) | Our Approach (Isolated `work`/`personal` + Chezmoi + OpenCode v2) |
|---------|------------------------------------------------|-------------------------|------------------------------------------|-------------------------------------------------------------------|
| **Cross-Project Recall** | None (user file is global static text; auto memory is per-repo `~/.claude/projects/<repo>/`) | Per-project by default; cross-project search supported, Beacon compiles reusable skills | Built-in via Wings, Rooms, Halls, and Tunnels | Built-in *within* each isolated context (`work` repos see `work`, `personal` repos see `personal`) |
| **Work / Personal Physical Isolation** | Partial (`~/.claude/CLAUDE.md` is global and mixes everything) | Single local store (`~/.claude-mem` / JSONL) or hosted cloud; no native physical split | Single default `~/.mempalace/palace` DB; wings are logical only | **Strict physical separation** (two isolated stores + path-based deterministic routing + fail-closed guard) |
| **Capture Mechanism** | Manual edits + implicit agent notes (`MEMORY.md`) | Always-on second observer LLM (`claude-mem`) or session-replay extraction (`Beacon`) | GSD phase-boundary hooks (`discuss/plan/verify/ship`) + `auto_capture_hooks` (unimplemented) | **GSD phase-boundary capture** (zero per-turn LLM tax) + optional OpenCode v2 `compaction` hook for ad-hoc sessions |
| **Temporal Validity / Staleness** | None — stale lines accumulate until manually pruned | Timestamped logs/observations; limited explicit invalidation | SQLite temporal KG (`valid_from` / `valid_to` via `mempalace_kg_invalidate`) | Temporal KG with supersession + verbatim drawers + `.planning/` preserved as repo ground truth |
| **Token / Context Hygiene** | Degrades past ~200 lines; `MEMORY.md` caps at 200 lines / 25KB | Progressive index injection at session start | L0+L1 wake-up (~170–900 tokens) + on-demand L2/L3 search | Bounded wake-up + distilled `MEMORY-RECALL.md` + OpenCode `instructions.entry` |
| **Cross-OS Reproducibility** | Manual or symlinked per machine | Manual install + optional paid cloud sync | Manual `mempalace init` + per-repo `.planning/config.json` | **Automated via `chezmoi`** (`Brewfile`/`Pacfile`, `.chezmoi.toml.tmpl`, `run_onchange_setup-opencode.sh.tmpl`) |

## Sources

- Local codebase & GSD runtime inspection:
  - `/Users/dmirtillo/projects/software/dotfiles/.planning/PROJECT.md`
  - `/Users/dmirtillo/projects/software/dotfiles/dot_gitconfig.tmpl` (existing `gitdir:~/projects/work/` isolation pattern)
  - `/Users/dmirtillo/projects/software/dotfiles/run_onchange_setup-opencode.sh.tmpl`
  - `/Users/dmirtillo/projects/software/dotfiles/.opencode/skills/spike-findings-dotfiles/references/opencode-gsd.md`
  - `/Users/dmirtillo/.claude/gsd-core/bin/lib/capability-registry.cjs` (`mempalace` capability v1.7.0 schema, steps, contributions)
  - `/Users/dmirtillo/.claude/skills/gsd-mempalace-capture/SKILL.md`
  - `/Users/dmirtillo/.claude/skills/gsd-mempalace-recall/SKILL.md`
  - `/Users/dmirtillo/.claude/agents/gsd-mempalace-curator.md`
  - `/Users/dmirtillo/.claude/skills/gsd-thread/SKILL.md` & `/Users/dmirtillo/.claude/gsd-core/workflows/thread.md`
  - `/Users/dmirtillo/.claude/skills/gsd-graphify/SKILL.md`
- OpenCode v2 documentation:
  - [OpenCode Config](https://opencode.ai/docs/config/) — hierarchical config precedence, `{env:}`/`{file:}` variables, `policies`, `mcp`
  - [OpenCode Plugins](https://opencode.ai/docs/plugins/) & [Server Plugin API](https://opencode.ai/docs/build/plugins/server) — `ctx.location`, `ctx.mcp.transform`, `ctx.session.hook("prompt" | "context" | "compaction")`, `ctx.session.instructions.entry`
- MemPalace & modern agent memory references:
  - [MemPalace CLI Reference](https://mempalaceofficial.com/reference/cli.html) & [Configuration Guide](https://mempalaceofficial.com/guide/configuration.html) — `--palace`, `MEMPALACE_PALACE_PATH`, storage backends, `export`, `logstream`
  - [MemPalace Architecture Overview (L0–L3, AAAK, Temporal KG)](https://recca0120.github.io/en/2026/04/08/mempalace-ai-memory-system/)
  - [AI Coding Agent Memory Tools Compared (CLAUDE.md, Auto Memory, claude-mem, Beacon, Shared Kiro Crew, Nimbalyst Wiki)](https://nimbalyst.com/blog/ai-agent-memory-tools-compared/)

---
*Feature research for: Cross-Project Shared Memory (Work / Personal) on OpenCode v2 + GSD + Chezmoi*
*Researched: 2026-12-14*
