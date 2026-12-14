# Stack Research

**Domain:** Cross-Project Shared Memory with Strict Physical `work`/`personal` Isolation (OpenCode v2 + GSD + Chezmoi)
**Researched:** 2026-12-14
**Confidence:** HIGH

## Recommended Stack

**Use MemPalace (`mempalace`, latest unpinned) installed via `uv tool install --python 3.14`, provisioned as two physically separate palaces (`work` and `personal`) with isolated `MEMPALACE_CONFIG_DIR` roots, routed deterministically by project path (`mempalace-ctx` + OpenCode v2 plugin/directory config), while retaining Graphify (`graphifyy`) for repo-local AST graphs.**

**Why this stack:**
1. **Native GSD wiring already exists:** `@opengsd/gsd-core` (1.25.0) already ships the `mempalace` capability schema (`v1.7.0` in `capability-registry.cjs`) plus `gsd-mempalace-recall`, `gsd-mempalace-capture`, and `gsd-mempalace-curator` (temporal KG supersession, verbatim drawers, L0+L1 wake-up, `onError: skip`, `memory_mode: augment`). Adopting anything else forfeits GSD's built-in phase-boundary recall/capture lifecycle or forces maintaining custom skill forks.
2. **Zero API-key, local-first storage:** MemPalace's default embedded stack (`chromadb` + SQLite temporal KG + local ONNX `all-MiniLM-L6-v2` / `embeddinggemma`) runs offline with zero cloud SaaS and zero per-turn observer LLM cost.
3. **True physical isolation is achievable — with specific flags:** Inspecting `mempalace` `3.12.0` internals (`paths.py`, `config.py`, `mcp_server/_guards.py`, `mcp_proxy.py`) confirms that two separate `--palace` directories *plus* separate `MEMPALACE_CONFIG_DIR` directories achieve complete physical isolation of vectors (`chroma.sqlite3`), temporal KG (`knowledge_graph.sqlite3`), hallways (`hallways.sqlite3`), tunnels (`tunnels.json`), config (`config.json`), and people maps (`people_map.json`) — while locks and HTTP hub discovery under `~/.mempalace` are SHA-256 keyed per canonical palace path.
4. **Python 3.15 incompatibility is solved identically to `markitdown-mcp`:** `mise` `python = "latest"` is already `3.15.3`, and `onnxruntime` (`1.32.0`) lacks `cp315` wheels (and `graphifyy` explicitly caps `<3.15`). `run_onchange_setup-opencode.sh.tmpl` already solves this pattern via `uv tool install --python 3.14` — pinning the *Python interpreter minor version* where native wheels require it, while leaving `mempalace` and `graphifyy` themselves **unpinned (`always latest`)**.

### Core Technologies

| Technology | Version (Verified 2026-12-14) | Purpose | Why Recommended |
|------------|-------------------------------|---------|-----------------|
| **MemPalace (`mempalace`)** | `3.12.0` (PyPI, `always latest` via `uv`) | Cross-project verbatim memory, semantic search, L0+L1 wake-up, and SQLite temporal KG (`valid_from` / `valid_to` / `supersede`) | Only local-first memory system with native `@opengsd/gsd-core` capability (`v1.7.0`), `mempalace-mcp` thin stdio/HTTP proxy (~22 MB idle), and built-in `export` to inspectable Markdown. |
| **ChromaDB (`chromadb`)** | `1.5.9` (transitive `>=1.5.4,<2`, `cp39-abi3`) | Embedded local vector + SQLite/FTS5 store (`chroma.sqlite3`) | MemPalace's primary, integrity-checked storage backend (`PRAGMA quick_check` startup gate, WAL + single-writer flock lease, zero external daemon required). |
| **MemPalace Temporal KG (`sqlite3`)** | Built into `mempalace` | Entity-relationship facts with `valid_from` / `valid_to` and atomic `supersede` | Prevents stale-fact poisoning across phases/projects using stdlib SQLite (`<palace>/knowledge_graph.sqlite3` when `--palace` is passed). |
| **OpenCode v2 + `@opencode-ai/plugin`** | CLI `v2.5.1` / SDK `1.19.6` (`@latest`) | Agent host, directory-scoped config merge, server plugin transforms & hooks | Exposes `ctx.location.project.canonical`, `ctx.mcp.transform`, `ctx.session.instructions.entry`, and `ctx.session.hook("compaction")` for ad-hoc (non-GSD) sessions and dynamic MCP routing. |
| **`@opengsd/gsd-core`** | `1.25.0` (`latest` via `mise`) | Phase-boundary workflow engine (`mempalace` capability `v1.7.0`) | Provides `gsd-mempalace-recall` (`discuss:pre`/`plan:pre`), `gsd-mempalace-capture` (`discuss/plan/execute/verify:post`), and `gsd-mempalace-curator` (`ship:post`). |
| **`uv` (`uv tool` / `uvx`)** | `0.13.15` (Homebrew / Pacman) | Isolated Python `3.14` CLI/MCP runtime manager across macOS & Arch | Decouples MemPalace/Graphify from rolling system Python (`3.15.3` via `mise` / Arch) without pinning package versions. |
| **Path Router Shim (`mempalace-ctx`)** | Repo-authored POSIX shell/Python script (~40 lines) | Deterministic `work` / `personal` / fail-closed routing for **both** MCP and GSD CLI calls | GSD skills call *both* MCP tools and shell CLI (`mempalace wake-up`, `mempalace mine`, `mempalace sync`). A shared router guarantees neither channel ever hits `~/.mempalace/palace`. |

### Supporting Libraries

| Library | Version (Verified 2026-12-14) | Purpose | When to Use |
|---------|-------------------------------|---------|-------------|
| **Graphify (`graphifyy`)** | `0.9.130` (PyPI, `requires-python >=3.11.5,<3.15`) | Repo-local structural AST + Leiden community graph (`.planning/graphs/graph.json`) | Keep alongside MemPalace under `memory_mode: augment`. Tree-sitter AST indexing runs with zero LLM cost for code structure; MemPalace handles cross-project decisions/learnings. |
| **`onnxruntime` (via `mempalace[coreml]` on macOS or default CPU)** | `1.32.0` (`cp311–cp314` wheels) | Local ONNX inference for `all-MiniLM-L6-v2` / `embeddinggemma` | Automatic on CPU; add `[coreml]` extra on Apple Silicon macOS for Neural Engine acceleration if mining large repos. |
| **`mempalace` `sqlite_exact` backend** | Built into `mempalace 3.12.0` | Pure-SQLite exact cosine + FTS fallback (no Chroma/HNSW native bindings) | Use via `--backend sqlite_exact` if a machine hits Chroma HNSW segment issues or tight RAM limits. |
| **`mempalace[extract]`** | Optional extra (`markitdown[docx,pdf,pptx,xlsx]`, `striprtf`) | `mempalace mine --mode extract` for binary office docs | Only if mining PDF/DOCX/PPTX specs directly into a palace (already partially covered by `markitdown-mcp`). |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| **Chezmoi** | Cross-OS templating & provisioning | Templates `.chezmoi.toml.tmpl` context roots (`work_roots`, `personal_roots`), `mempalace-ctx` wrapper, OpenCode v2 plugin, and `run_onchange_setup-opencode.sh.tmpl`. **Never store memory DBs inside the dotfiles repo.** |
| **`mempalace` CLI (`export`, `integrity-check`, `repair`)** | Auditing, Markdown export, SQLite/HNSW health | `mempalace --palace <dir> export <out>` dumps human-grepable Markdown per wing/room to audit for work/personal leakage or secrets. |
| **`hyperfine`** | Zsh startup regression guard | Verify shell startup stays `<120ms` (currently `~96ms`) — zero Python/MemPalace imports in `dot_zshrc.tmpl`. |

## Installation

Follow the repository's `always latest` policy (no package version pins) and reuse existing `uv` + `mise` + `bun` tooling already in `Brewfile`, `Pacfile`, and `run_onchange_setup-opencode.sh.tmpl`.

```bash
# macOS & Arch Linux (via uv — avoids Python 3.15 wheel breakage on both OSes)
# Install/upgrade latest unpinned releases onto a uv-managed Python 3.14 venv:
uv tool install --upgrade --python 3.14 mempalace
# Optional on Apple Silicon macOS for Neural Engine acceleration:
# uv tool install --upgrade --python 3.14 "mempalace[coreml]"

# Companion repo-local AST graph (optional but natively wired in GSD):
uv tool install --upgrade --python 3.14 graphifyy

# OpenCode v2 plugin SDK (already managed unpinned in ~/.config/opencode/package.json):
# "@opencode-ai/plugin": "*"  (installed via bun update / npm install @opencode-ai/plugin@latest)
```

**Isolated Data & Config Directories (outside `dotfiles`):**
```text
~/.local/share/memory/
├── work/
│   ├── palace/          # --palace target (chroma.sqlite3, knowledge_graph.sqlite3, logstream.sqlite3)
│   ├── config/          # MEMPALACE_CONFIG_DIR (config.json, people_map.json, identity.txt)
│   ├── tunnels.json     # Auto-placed at dirname(palace_path)
│   └── hallways.sqlite3 # Auto-placed at dirname(palace_path)
└── personal/
    ├── palace/
    ├── config/
    ├── tunnels.json
    └── hallways.sqlite3
```

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| **MemPalace (`3.12.0`, dual `--palace` + split `MEMPALACE_CONFIG_DIR`)** | **Single MemPalace (`~/.mempalace/palace` with `--wing work` / `--wing personal`)** | **Never for strict isolation.** Logical wings share one `chroma.sqlite3`, one `knowledge_graph.sqlite3`, `tunnels.json`, and backup/sync root; one unscoped `mempalace_search` or `mempalace_find_tunnels` leaks across boundaries. |
| **MemPalace (`3.12.0`)** | **QMD (`@tobilu/qmd` `2.9.0`, Node >=22)** — local Markdown + BM25 + `sqlite-vec` + `node-llama-cpp` GGUF reranker (`qmd mcp --index work\|personal`) | Choose QMD if you decide to drop ChromaDB/Python completely and manage memory purely as curated Markdown files indexed via `--index` partitions. Trade-off: loses GSD's native `mempalace` skills and temporal `valid_from`/`valid_to` KG supersession (you would build custom GSD skills/hooks). |
| **MemPalace (`3.12.0`)** | **`mcp-memory-service` (`13.3.0`, PyPI)** — FastAPI + `aiosqlite` + ONNX + causal KG | Choose if you want a central always-on HTTP/OAuth memory service shared across multiple machines/frameworks (LangGraph/CrewAI) with a web dashboard. Overkill for a local single-developer dotfiles setup and lacks GSD integration. |
| **MemPalace (`3.12.0`)** | **`basic-memory` (`1.1.0`, PyPI, AGPL-3.0)** — Markdown-first + SQLite + `fastembed` + `fastmcp` | Choose if Obsidian-style human-authored bidirectional Markdown notes are the primary artifact rather than GSD phase capture (`CONTEXT`/`PLAN`/`SUMMARY`). Pulls heavy `fastapi`/`asyncpg`/`fastembed` stack, requires Python `>=3.12`, and has no temporal KG invalidation or GSD hooks. |
| **MemPalace (`augment` mode) + Graphify** | **MemPalace (`replace` mode)** | Never replace `.planning/` repo files (`STATE.md`, `CONTEXT.md`, `PLAN.md`, `graphs/graph.json`): keeping `.planning/` in git keeps repos self-contained on fresh clones or teammate machines. |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| **Single shared palace with `--wing` filtering** | Logical metadata filters do not isolate `mempalace_find_tunnels`, unscoped `mempalace_search`, `knowledge_graph.sqlite3`, or machine backups/sync. | Two physically separate `--palace` directories + two `MEMPALACE_CONFIG_DIR` directories, enforced by `mempalace-ctx`. |
| **`MEMPALACE_PALACE_PATH` alone (without `--palace`)** | Verified in `mempalace/paths.py` (`historical_knowledge_graph_path`) and `mcp_server/_guards.py` (`_palace_flag_given`): when `explicit=False` and `~/.mempalace/knowledge_graph.sqlite3` exists with rows, MemPalace silently falls back to reading/writing that shared legacy KG! | Always pass `--palace <dir>` **and** set `MEMPALACE_PALACE_PATH=<dir>` + `MEMPALACE_CONFIG_DIR=<cfg_dir>`, and keep `~/.mempalace/palace` & `~/.mempalace/knowledge_graph.sqlite3` absent/unused. |
| **Unpinned Python 3.15 (`mise` `python = "latest"` = `3.15.3`)** | `onnxruntime` `1.32.0` only publishes `cp311–cp314` wheels; `graphifyy` `0.9.130` explicitly specifies `requires-python = ">=3.11.5,<3.15"`. | `uv tool install --python 3.14 mempalace` and `uv tool install --python 3.14 graphifyy` (matching `markitdown-mcp` in `run_onchange_setup-opencode.sh.tmpl`). |
| **Arch AUR `python-mempalace` / `graphify` via `Pacfile`** | Although AUR currently tracks `3.12.0-1` and `0.9.130-1`, Arch AUR Python packages bind to Arch's rolling system Python (`/usr/lib/python3.x/site-packages`), breaking whenever Arch advances to Python 3.15 before `onnxruntime`/`graphifyy` catch up. | Install `uv` via `Pacfile` (already present) and provision `mempalace`/`graphifyy` uniformly via `uv tool install --python 3.14` on both macOS and Arch. |
| **MemPalace `milvus` / `pgvector` / `qdrant` backends** | Extra server daemons (`pgvector`/Qdrant) or `pymilvus`/`milvus-lite` native bloat provide zero single-machine benefit over embedded Chroma + SQLite KG. | Default `chroma` backend (or built-in `sqlite_exact` if a lightweight fallback is needed). |
| **Mixing OpenCode `config.mcp.<name>` and `config.mcp.servers.<name>`** | `run_onchange_setup-opencode.sh.tmpl` currently executes `delete config.mcp.servers` and writes flat `config.mcp["<name>"]` (V1-compat layout), while OpenCode v2.5.1's documented schema uses `mcp.servers.<name>` (and `disabled: true`, not `enabled`). Mixing both across global and project `opencode.jsonc` causes subtle merge/override failures. | Standardize `run_onchange_setup-opencode.sh.tmpl` on OpenCode v2's `mcp.servers.<name>` schema (or route via an OpenCode v2 plugin's `ctx.mcp.transform` editor), keeping one consistent shape. |
| **Pre-warming MemPalace or exporting dynamic paths in `.zshrc`** | Importing Python/Chroma/ONNX takes hundreds of ms–seconds and breaks the `<120ms` Zsh startup budget. | Lazy MCP startup via OpenCode + on-demand `mempalace-ctx` routing when invoked. |

## Stack Patterns by Variant

**If running in a `work` vs `personal` repo (OpenCode MCP + GSD CLI parity):**
- Use a single deterministic path-matching router (`mempalace-ctx`, matching `dot_gitconfig.tmpl`'s `~/projects/work/` vs `~/projects/software/` split + `.chezmoi.toml.tmpl` configured roots) invoked by **both** OpenCode's MCP local server (`command: ["mempalace-ctx", "mcp"]`, inheriting the project `cwd`) and GSD skills/shell commands (`mempalace-ctx cli ...` or `mempalace` wrapper in `~/.local/bin` before `~/.local/share/uv` or resolving `mempalace` binary).
- Because OpenCode v2 runs one local MCP server per project directory by default (`pool: false` for local servers unless opted in), passing `mempalace-ctx mcp` from each project's `cwd` spawns an isolated `mempalace-mcp --palace <context-palace>` process scoped strictly to that directory's context.
- **Fail-closed guard:** If `cwd` / git toplevel is outside configured `work` and `personal` roots (e.g., `/tmp`, `~/Downloads`), `mempalace-ctx` refuses writes (exit non-zero / `--read-only` or disabled), never falling back to `work` or `~/.mempalace/palace`.

**If capturing ad-hoc (non-GSD) OpenCode sessions:**
- Use a local OpenCode v2 server plugin (`~/.config/opencode/plugins/memory-context/index.ts` using `@opencode-ai/plugin`) because GSD's `mempalace.auto_capture_hooks` is currently unimplemented (`hooks: []`).
- Because `ctx.location.project.canonical` identifies the project root, the plugin can inject bounded L0+L1 context via `ctx.session.instructions.entry`, dynamically gate/disable the `mempalace` MCP server via `ctx.mcp.transform` on unmapped paths, and summarize/flush pre-compaction takeaways via `ctx.session.hook("compaction")`.

**If running many concurrent subagents against one palace:**
- Use `mempalace-mcp` normally: in `3.12.0`, `mempalace-mcp` is a ~22 MB thin stdio proxy that auto-discovers a live per-palace HTTP hub (`mempalace serve --palace <dir>`) via SHA-256 `palace_key`, and otherwise falls back to a per-call flock lease (`_acquire_mcp_writer_lock`) so concurrent agents don't corrupt `chroma.sqlite3` or HNSW.
- Note: Do **not** launch a single shared `mempalace serve` without `--palace`; if daemonized, each context (`work`, `personal`) requires its own separate `mempalace serve --palace <dir> --port <distinct-port>` process.

**If syncing across macOS and Arch Linux:**
- Decouple sync by physical directory: `personal` (`~/.local/share/memory/personal/`) can sync via Syncthing or a private encrypted git repo (never `dotfiles`); `work` (`~/.local/share/memory/work/`) stays local-only or on work-approved encrypted storage.
- Never sync live WAL/Chroma files while an MCP server or `mempalace mine` holds locks; use `mempalace --palace <dir> export` for portable Markdown snapshots or pause writers before syncing.

## Version Compatibility

| Package A | Compatible With | Notes |
|-----------|-----------------|-------|
| `mempalace 3.12.0` | `python >=3.10, <=3.14` (`uv --python 3.14`) | `chromadb 1.5.9` is `cp39-abi3` and `tokenizers 0.23.3` is `cp310-abi3`, **but** `onnxruntime 1.32.0` has no `cp315` wheel and `mise` `python = "latest"` is `3.15.3`. Also note `mempalace/mcp_server/_session.py` warns that on Python `3.14` + Apple Silicon, ChromaDB's *default* EF loader can SIGSEGV if `embedding_function` isn't resolved explicitly — MemPalace `3.12.0` handles this internally via `ChromaBackend._resolve_embedding_function()`, making `3.12.0+` mandatory on Apple Silicon + Python 3.14. |
| `graphifyy 0.9.130` | `python >=3.11.5, <3.15` (`uv --python 3.14`) | `pyproject.toml` explicitly rejects `3.15+`. Runs cleanly on the same `uv` Python `3.14` toolchain as `mempalace`. |
| `@opengsd/gsd-core 1.25.0` | `mempalace 3.12.0` + `node >=24.0.0` | GSD `mempalace` capability `v1.7.0` invokes `mempalace_search`, `mempalace_add_drawer`, `mempalace_check_duplicate`, `mempalace_kg_{add,invalidate,query,timeline}`, `mempalace_diary_write`, `mempalace_find_tunnels`, `mempalace_create_tunnel`, `mempalace wake-up`, `mempalace mine`, and `mempalace sync` — all verified present in `mempalace 3.12.0`. |
| `opencode v2.5.1` | `@opencode-ai/plugin 1.19.6` | Official V2 config schema places MCP servers under `mcp.servers.<name>` (`disabled: true` to disable) and uses `plugins` (plural). `run_onchange_setup-opencode.sh.tmpl` currently strips `mcp.servers` and writes `mcp.<name>` (`enabled: true`); align on `mcp.servers` before introducing directory-level `opencode.jsonc` MCP overrides. |
| `@tobilu/qmd 2.9.0` (Alt) | `node >=22.0.0` | Compatible with `mise` `node = "lts"` if ever chosen as a Markdown-only alternative. |

## Sources

- **MemPalace (`3.12.0`) — verified source & PyPI metadata (HIGH confidence):**
  - PyPI JSON API: `https://pypi.org/pypi/mempalace/json`, `https://pypi.org/pypi/chromadb/json`, `https://pypi.org/pypi/onnxruntime/json`, `https://pypi.org/pypi/tokenizers/json` (verified `2026-12-14`)
  - Upstream source (`develop` branch): `pyproject.toml`, `mempalace/paths.py` (`config_dir`, `state_home`, `knowledge_graph_path`, `palace_key`), `mempalace/config.py` (`palace_path`, `tunnel_file`, `hallway_file`), `mempalace/mcp_proxy.py` (thin proxy + `HubClient.discover`), `mempalace/mcp_server/__init__.py`, `_guards.py` (`_palace_flag_given`), `_session.py` (Python 3.14 Apple Silicon EF handling), `runtime.py`, `knowledge_graph.py`, `server_registry.py`
  - Arch AUR RPC API: `https://aur.archlinux.org/rpc/v5/info?arg[]=python-mempalace` (`3.12.0-1`)
- **Graphify (`0.9.130`) — verified source, PyPI, AUR (HIGH confidence):**
  - PyPI JSON API: `https://pypi.org/pypi/graphifyy/json` (`requires-python <3.15,>=3.11.5`)
  - Upstream `v8/pyproject.toml` (`Graphify-Labs/graphify`)
  - Arch AUR RPC API: `https://aur.archlinux.org/rpc/v5/info?arg[]=graphify` (`0.9.130-1`)
- **OpenCode (`v2.5.1`) & GSD (`1.25.0`) — verified docs & local runtime (HIGH confidence):**
  - Official docs: `https://opencode.ai/docs/config/`, `https://opencode.ai/docs/mcp-servers/`, `https://opencode.ai/docs/plugins/`, `https://opencode.ai/docs/build/plugins/server`
  - Local GSD runtime: `~/.claude/gsd-core/bin/lib/capability-registry.cjs` (`mempalace` capability `v1.7.0`), `gsd-mempalace-{recall,capture}/SKILL.md`, `gsd-mempalace-curator.md`, `gsd-graphify/SKILL.md`
  - Repo setup: `run_onchange_setup-opencode.sh.tmpl`, `private_dot_config/mise/config.toml.tmpl`, live `~/.config/opencode/opencode.json`
- **Alternative Memory MCPs — verified PyPI/npm metadata (HIGH confidence):**
  - `@tobilu/qmd` `2.9.0`: npm registry + `https://github.com/tobi/qmd` (`README.md`)
  - `mcp-memory-service` `13.3.0`: `https://pypi.org/pypi/mcp-memory-service/json`
  - `basic-memory` `1.1.0`: `https://pypi.org/pypi/basic-memory/json`

---
*Stack research for: Cross-Project Shared Memory (Work / Personal Physical Isolation) on OpenCode v2 + GSD + Chezmoi*
*Researched: 2026-12-14*
