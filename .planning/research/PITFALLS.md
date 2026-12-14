# Pitfalls Research

**Domain:** Cross-project shared AI memory (`work` / `personal` isolation) for OpenCode + GSD, managed via `chezmoi` on macOS and Arch Linux
**Researched:** 2026-12-14
**Confidence:** HIGH (grounded in repo inspection of `run_onchange_setup-opencode.sh.tmpl`, `dot_zshrc.tmpl`, `dot_gitconfig.tmpl`, `.chezmoiignore`, `.gitignore`, `gsd-mempalace-*` skills, and verified 2026 upstream MemPalace v3.3–v3.12 / OpenCode 2.x issues)

## Critical Pitfalls

### Pitfall 1: Wing-Only Isolation in a Shared Palace Leaks Across Contexts

**What goes wrong:**
Work code snippets, architecture decisions, customer/project names, or credentials stored in a `work` wing surface inside a `personal` OpenCode session (and vice versa), contaminating prompts sent to external LLM endpoints and violating employer data boundaries.

**Why it happens:**
Upstream MemPalace treats *wings* as the logical isolation primitive inside a single global palace (`~/.mempalace/palace`). However, wing isolation is metadata-filtering only — not physical separation:
- `mempalace_search` searches across **all** wings whenever the LLM omits the optional `wing` parameter.
- `mempalace_list_wings`, `mempalace_get_taxonomy`, `mempalace_traverse`, and `mempalace_find_tunnels` explicitly enumerate and bridge across wings in the same palace.
- `gsd-mempalace-curator` runs `mempalace_find_tunnels` and `mempalace_create_tunnel` when `cross_project_tunnels` is enabled, actively linking wings that share room names (`decisions`, `planning`, `problems`).
- `mempalace wake-up` or global status calls expose taxonomy summaries across wings.

**How to avoid:**
Enforce **physical palace isolation** (two completely separate palaces, databases, and config directories: one for `work`, one for `personal`) instead of relying on `wing` filters inside one palace. Keep wings strictly for *intra-context* cross-project sharing (e.g., sharing patterns across multiple work repos inside the `work` palace, or across multiple personal repos inside the `personal` palace). Keep `cross_project_tunnels` scoped to within each isolated palace.

**Warning signs:**
- `mempalace_get_taxonomy` or `mempalace_list_wings` invoked from a personal repo lists work project names.
- `MEMORY-RECALL.md` contains decisions or entity names from an unrelated context.
- A single `palace_path` appears in `~/.config/mempalace/config.json` or `~/.mempalace/config.json`.

**Phase to address:**
Architecture & ADR Phase (lock physical dual-palace decision before any installation or capture).

---

### Pitfall 2: Incomplete Palace Path Isolation Leaves Shared State Behind (`known_entities.json`, `tunnels.json`, `hallways.sqlite3`, `knowledge_graph.sqlite3`)

**What goes wrong:**
Setting only `--palace` or `MEMPALACE_PALACE_PATH` separates the ChromaDB vector folder, but MemPalace silently reads/writes shared entity registries, knowledge graphs, tunnel files, and hallway state across `work` and `personal` — leaking entity names (clients, coworkers, internal projects) and splitting KG facts across files.

**Why it happens:**
MemPalace's path resolution has multiple documented traps across v3.3–v3.12:
1. **Shared parent-directory siblings (Issue #2710, open as of Oct/Nov 2026):** `MempalaceConfig.tunnel_file` and `hallway_file` resolve to `os.path.dirname(self.palace_path)` (`tunnels.json`, `hallways.json`, `hallways.sqlite3`). If both palaces live under one parent directory (e.g., `~/.local/share/mempalace/work` and `~/.local/share/mempalace/personal`), both palaces silently share the exact same `tunnels.json` and `hallways.sqlite3`!
2. **Global `known_entities.json` (Discussion #1220, `miner.py`):** `known_entities.json` lives in `paths.state_path(...)` (under `config_dir`), not inside `palace_path`. Sharing `config_dir` merges extracted work entities and topics (`topics_by_wing`) into personal runs.
3. **v3.12.0 Knowledge Graph split rule:** In MemPalace 3.12.0, palaces selected via `MEMPALACE_PALACE_PATH` or `config.json` (rather than `--palace`) continue using `~/.mempalace/knowledge_graph.sqlite3` if it already contains facts, and any pre-existing `~/.mempalace/{config.json,people_map.json,palace/chroma.sqlite3}` overrides `$XDG_CONFIG_HOME/mempalace` (PR #148).

**How to avoid:**
- Isolate **both** `MEMPALACE_CONFIG_DIR` and `MEMPALACE_PALACE_PATH` into completely separate parent trees:
  - Work: `MEMPALACE_CONFIG_DIR=~/.config/mempalace-work` and `palace_path=~/.local/share/mempalace-work/palace`
  - Personal: `MEMPALACE_CONFIG_DIR=~/.config/mempalace-personal` and `palace_path=~/.local/share/mempalace-personal/palace`
- Never store `work` and `personal` palaces as siblings in the same parent directory.
- Ensure no legacy `~/.mempalace/` directory exists (or migrate and remove it) so XDG/explicit config resolution never silently falls back to `~/.mempalace`.
- Verify where `knowledge_graph.sqlite3`, `tunnels.json`, `hallways.sqlite3`, `known_entities.json`, and `locks/` are written for both contexts.

**Warning signs:**
- `~/.mempalace/` exists and updates timestamps during sessions.
- `tunnels.json` or `hallways.sqlite3` exists in a shared parent directory of both palaces.
- Work entity names appear in `known_entities.json` while running `mempalace init` / `mine` in a personal repo.

**Phase to address:**
Core Isolation & Routing Phase (directory layout, env wrapper, and migration check).

---

### Pitfall 3: Global OpenCode MCP Registration, Connection Pooling & Eager Dual-Spawn

**What goes wrong:**
Either (a) a single global `mempalace` MCP server in `~/.config/opencode/opencode.json` attaches the wrong store or shares one pooled process across `work` and `personal` directories, OR (b) registering both `mempalace-work` and `mempalace-personal` globally spawns both heavy Python servers on every OpenCode start and lets the LLM invoke `mempalace-work_*` tools during personal sessions (and vice versa).

**Why it happens:**
- **OpenCode eager MCP startup (Issue #53028):** OpenCode spawns every enabled MCP server declared in config at session startup — there is no lazy/on-demand MCP start. Two Python/ChromaDB/ONNX servers double startup latency and RSS RAM (~300–600 MB+ per process) on every session, even sessions that never touch memory.
- **OpenCode MCP pooling (PR #65625 / Issue #63964):** OpenCode 2.x pools user-global local stdio MCP servers that share identical `command`, `cwd`, and `environment` across directories. A pooled single server with fixed `cwd: "~"` cannot swap context per project. Conversely, unpooled global stdio servers spawn N copies across N loaded directories (Issue #51003: 29 dirs → ~175 processes / 12 GB RAM).
- **LLM tool surface confusion:** If both `mempalace-work` and `mempalace-personal` tools appear in the model's tool catalog simultaneously, tool selection errors cause direct cross-context writes/reads.

**How to avoid:**
- **Never expose both contexts' MCP tools in the same OpenCode session.**
- Route context *at session launch / per workspace* via one of two clean patterns:
  1. **Context-aware launcher / per-project config:** An `opencode()` / wrapper launcher or per-directory `.opencode/opencode.json` (plus `cwd`-aware MCP wrapper script) that resolves `work` vs `personal` *before* OpenCode connects to the MCP server, binding only the matching `MEMPALACE_CONFIG_DIR` / `MEMPALACE_PALACE_PATH` (and distinct OpenCode pool key/env!).
  2. **Separate local HTTP hubs (`mempalace serve`):** Run two isolated single-writer HTTP hubs on distinct localhost ports/configs (`work` hub vs `personal` hub, or start-on-demand via `systemd --user` / `launchd` with separate `MEMPALACE_CONFIG_DIR`), and attach **only** the matching endpoint to the active session.
- If using OpenCode's `pool: true` for same-context sharing across multiple worktrees/repos, ensure the `environment` object in `opencode.json` (or server name) differs strictly between `work` and `personal` so OpenCode's pool key never merges them.

**Warning signs:**
- `opencode mcp list` shows both `work` and `personal` memory servers active in one session.
- `ps aux | grep mempalace` shows multiple copies per project OR one process whose `MEMPALACE_CONFIG_DIR` points to `personal` while `pwd` is `~/projects/work/...`.
- OpenCode session startup stalls for >10s spawning unused memory servers.

**Phase to address:**
Chezmoi & OpenCode/GSD Wiring Phase (after ADR locks stdio-wrapper vs HTTP-hub model).

---

### Pitfall 4: Concurrent Writers Corrupting ChromaDB HNSW & FTS5 Indexes

**What goes wrong:**
Multiple OpenCode sessions, git worktrees, `gsd-mempalace-capture` CLI fallbacks (`mempalace mine`), and `gsd-mempalace-curator` subagents write concurrently to the same embedded ChromaDB palace, causing `malformed inverted index for FTS5 table`, `Quarantined invalid HNSW metadata`, `Error constructing hnsw segment reader`, SQLite/HNSW row divergence (up to 49% drawers invisible to vector search), or `SIGSEGV` crashes.

**Why it happens:**
Upstream MemPalace issues (#444, #1581, #1799, #1818, #1646, TribalScale 2026 post-mortem) document that embedded `chromadb.PersistentClient` maintains both `chroma.sqlite3` and out-of-band Rust HNSW `.bin` segment files (`link_lists.bin`). Even when `mine_palace_lock` serializes writes, two long-lived `mempalace-mcp` stdio processes hold stale in-memory `PersistentClient` HNSW state and flush over each other, or trigger mtime-driven HNSW reloads/thrashing. Furthermore:
- `gsd-mempalace-capture/SKILL.md` falls back to `mempalace mine "$STAGE" --wing <wing>` in headless/subagent runs — while the parent OpenCode session still holds `mempalace-mcp` open.
- Multiple parallel OpenCode tabs/worktrees in `~/projects/work/*` each spawn an independent stdio `mempalace-mcp` targeting the same `work` palace unless serialized behind a single writer.

**How to avoid:**
- **Single-writer architecture per palace:** Use either MemPalace v3.7.0+ hub mode (`mempalace serve` per context on distinct ports — stdio proxies forward automatically to the live hub, and reads run concurrently while writes hold an exclusive RW lock) OR MemPalace's single-writer daemon (`mempalace daemon`) / `sqlite_exact` backend if scale permits.
- **Avoid mixed direct-MCP + direct-CLI writes without hub forwarding:** Ensure CLI `mempalace mine` / `gsd-mempalace-capture` routes through the same active hub/daemon (or `--daemon`) when one is running, and verify `MEMPALACE_HUB_FORWARD` is not disabled.
- **Keep automated, versioned backups before compaction/repair:** Configure `max_backups` and snapshot before `mempalace repair` or `sync --apply`.

**Warning signs:**
- `Skipping auto-ingest: mine already running` or `MineAlreadyRunning` errors during GSD phase transitions.
- `Quarantined invalid HNSW metadata` or `database disk image is malformed` in MCP stderr logs.
- `mempalace_status` row count diverges from search results, or `mempalace_search` returns 0 hits for known drawers.

**Phase to address:**
Architecture & ADR Phase (backend + single-writer topology selection) and Chezmoi/OpenCode Wiring Phase (service supervision + capture routing).

---

### Pitfall 5: `run_onchange_setup-opencode.sh.tmpl` Clobbering Configs & Deleting GSD Artifacts

**What goes wrong:**
Running `chezmoi apply` silently overwrites custom MCP registrations in `~/.config/opencode/opencode.json`, deletes custom GSD hooks/skills placed in `~/.config/opencode/gsd-*`, or collides with `~/.claude/skills/gsd-mempalace-*`, breaking memory integration immediately after a dotfile update.

**Why it happens:**
Inspection of the current repository reveals three colliding mechanisms:
1. `run_onchange_setup-opencode.sh.tmpl` (lines 104–371) parses and rewrites `~/.config/opencode/opencode.json` in place whenever `AGENTS.md` or the script hash changes, and explicitly runs `delete config.mcp.servers;` (note: OpenCode V2 docs use `mcp.servers` while this script writes `config.mcp[name]` directly — any schema drift or manual key under managed names is overwritten).
2. `.chezmoiignore` (lines 48–50) excludes `.config/opencode/opencode.json` and `.config/opencode/plugins/**`, meaning `chezmoi diff` will **not** preview changes made by `run_onchange_setup-opencode.sh.tmpl` to `opencode.json`!
3. `run_onchange_setup-opencode.sh.tmpl` (lines 87–88) runs destructive cleanup:
   `rm -rf "$OC_CONFIG"/gsd-* "$OC_CONFIG"/.gsd-* "$OC_CONFIG/gsd-core" ... "$HOME/.agents/skills"/gsd-* ...`
   Any custom GSD memory scripts/hooks dropped directly into `~/.config/opencode/gsd-*` or `~/.agents/skills/gsd-*` are wiped on the next `chezmoi apply`.
4. `gsd-mempalace-capture` and `gsd-mempalace-recall` currently live in `~/.claude/skills/`, while `mise` installs `npm:@opengsd/gsd-core` (`latest`) and ECC is symlinked into `~/.config/opencode/{commands,prompts,instructions,skills}` via `.chezmoiexternal.toml`.

**How to avoid:**
- Manage all OpenCode memory MCP entries **exclusively** inside `run_onchange_setup-opencode.sh.tmpl` (or a dedicated chezmoi-managed file/wrapper referenced by it), never via ad-hoc `opencode mcp add`.
- Never place custom dotfiles-managed hooks or skills under paths glob-deleted by lines 87–88 (`$OC_CONFIG/gsd-*`, `$HOME/.agents/skills/gsd-*`); use a distinct namespace (e.g., `~/.local/bin/`, `~/.config/opencode/scripts/`, or `private_dot_config/`).
- Verify whether OpenCode's current `opencode.json` schema expects `mcp.<name>` vs `mcp.servers.<name>` on the installed `always latest` OpenCode version before writing config keys.
- Add an explicit post-`chezmoi apply` smoke check that verifies `opencode.json` retains memory MCP wiring and `gsd-core` still sees `gsd-mempalace-*` skills.

**Warning signs:**
- `chezmoi diff` shows no changes, yet `chezmoi apply` alters `~/.config/opencode/opencode.json` or removes GSD files.
- After editing `private_dot_config/private_opencode/AGENTS.md`, memory MCP vanishes from OpenCode.
- `gsd-mempalace-recall` works in Claude Code (`~/.claude/skills/`) but is missing or stale in OpenCode.

**Phase to address:**
Chezmoi & OpenCode/GSD Wiring Phase.

---

### Pitfall 6: Fail-Open Context Routing Mismatches (`dot_gitconfig.tmpl` vs Worktrees, Symlinks & Temp Paths)

**What goes wrong:**
A work repository located outside `~/projects/work/` (or opened via symlink, git worktree, or `tools.opencode.worktree_create`) fails to match the `work` path rule, silently falls back to `personal`, and writes proprietary work decisions into the personal memory palace.

**Why it happens:**
- `dot_gitconfig.tmpl` (line 46) already encodes a single path-based work boundary: `[includeIf "gitdir:~/projects/work/"]`.
- Naive string-prefix routing (`[[ "$PWD" == "$HOME/projects/work/"* ]]`) breaks when:
  - A user `cd`s through a symlink (macOS `/var` vs `/private/var`, or a `~/work -> ~/Documents/work` symlink) without resolving `realpath` / `pwd -P`.
  - OpenCode creates a git worktree outside `~/projects/work/` (or `tools.opencode.session.move` moves a session across directories mid-conversation — note OpenCode's system prompt explicitly warns that `session.move` changes working directory at the next safe boundary while MCP servers from the old session may still be attached!).
  - A repo starts with `personal` as the default fallback ("fail-open") when no `.planning/config.json` or path rule matches.
  - Git remote URLs vs directory paths disagree (e.g., cloning a company Bitbucket repo using `bitbucket_company_key` from `.chezmoi.toml.tmpl` into `~/Downloads` or `~/scratch`).

**How to avoid:**
- **Make `~/projects/work/` the canonical root AND add secondary signals + fail-closed behavior:**
  1. Resolve `realpath` (`pwd -P` and git toplevel `git rev-parse --show-toplevel`) before matching.
  2. Check explicit project override first (e.g., `.planning/config.json` `mempalace.context: "work" | "personal"` or a marker file), then canonical path (`~/projects/work/`), then git identity/remote (`git config user.email` matching `work_email` from `.chezmoi.toml.tmpl`, or corporate Bitbucket/GitHub org).
  3. **Fail closed (or read-only/disabled) on ambiguity or conflict:** If path says `personal` but `git config user.email == work_email` (or vice versa), refuse to attach memory and print a clear error rather than guessing. For ephemeral paths (`/tmp`, `/var/folders`, `~`), disable auto-capture (`capture_artifacts: false`) unless explicitly scoped.
  4. Never allow `session.move` across `work` ↔ `personal` boundaries without restarting/re-scoping the session.

**Warning signs:**
- `git config user.email` in a repo is `work_email`, while MemPalace targets `personal` (or `opencode` runs in `~/scratch` on a work tarball).
- Worktrees created in `/tmp` or `~/.local/share/...` lose `work` routing.
- `gsd-mempalace-capture` derives `wing` from `basename "$PWD"` and files a work repo's basename into the personal palace.

**Phase to address:**
Core Isolation & Routing Phase (classifier design + unit tests for symlinks, worktrees, and conflicting signals).

---

### Pitfall 7: Accidental Commit to Public `dotfiles` Repo & Cloud Sync Leaks / DB Corruption

**What goes wrong:**
(a) Work-context `.planning/.mempalace-stage/`, `MEMORY-RECALL.md`, `mempalace.yaml`, or SQLite files get committed and pushed to the public `dotfiles` GitHub repo; OR (b) placing the `work` and `personal` palaces in OneDrive/iCloud/Dropbox/Syncthing to sync between macOS and Arch Linux causes silent SQLite/HNSW corruption AND leaks personal memory into corporate OneDrive (employer DLP) or work IP into personal cloud storage.

**Why it happens:**
- **Git leak risk in `dotfiles`:** Inspection of `dotfiles/.gitignore` shows it ignores `*.key`, `*.pem`, `.env`, `.planning/scripts/`, and `.opencode/skills/*/sources/`, but does **not** ignore `*.sqlite3`, `*.db`, `.mempalace*`, `.planning/.mempalace-stage/`, `MEMORY-RECALL.md`, or `mempalace.yaml`. Note `.chezmoiignore` excludes `.planning` from *deployment to `$HOME`*, NOT from `git add`! Furthermore, `AGENTS.md` mandates "always commit and push immediately upon task or phase completion", increasing the risk of staging untracked `.planning/` artifacts if `git add -A` is run carelessly.
- **Cloud sync DB corruption:** ChromaDB (`chroma.sqlite3` + `-wal`/`-shm` + HNSW `.bin` segments) and `knowledge_graph.sqlite3` are live, multi-file transactional stores. File-level sync engines (OneDrive, iCloud Drive, Dropbox, Syncthing) sync individual files asynchronously out of transaction order, producing partial HNSW writes, orphaned WAL frames, and `(conflicted copy)` files that corrupt the index.
- **Cloud sync compliance leak:** OneDrive on a corporate tenant exposes synced files to employer IT/DLP; syncing a unified folder or personal palace there leaks personal data, while syncing work memory to personal iCloud/Syncthing leaks company data onto personal cloud servers.

**How to avoid:**
- **Gitignore & pre-commit guard:** Add `.mempalace*`, `.planning/.mempalace-stage/`, `**/MEMORY-RECALL.md`, `*.sqlite3*`, `chroma.sqlite3*`, and `mempalace.yaml` to global gitignore (`~/.gitignore_global`) AND `dotfiles/.gitignore`. Add a pre-commit check (notice `.pre-commit-config.yaml` is already referenced in `.chezmoiignore`) rejecting work-context markers or `.sqlite3` blobs in `dotfiles`.
- **Never point live palaces at OneDrive/iCloud/Dropbox/Syncthing:** Keep active palaces on local SSD (`~/.local/share/mempalace-{work,personal}/palace`).
- **Sync via explicit export/snapshot or server backend, never raw live files:** If cross-machine sync between macOS and Arch Linux is desired, either:
  - Sync an append-only/deterministic JSONL/Git artifact export (`mempalace export` / curated markdown/JSONL snapshots in separate encrypted/private repos: private work repo vs private personal repo) and rebuild/import locally, OR
  - Run `sqlite3 .backup` / cold snapshot scripts (never live WAL sync), keeping `work` sync strictly on work-approved channels and `personal` sync on personal channels.

**Warning signs:**
- `git status` in `dotfiles` shows `.planning/.mempalace-stage/` or `MEMORY-RECALL.md` as untracked.
- Sync conflict files (`chroma (conflicted copy).sqlite3`) appear in a cloud drive folder.
- Cloud sync client shows constant high CPU/bandwidth rewriting multi-megabyte `.bin`/`.sqlite3-wal` files during coding sessions.

**Phase to address:**
Architecture & ADR Phase (sync topology) + Core Isolation Phase (`.gitignore`, pre-commit hooks, local-only DB paths).

---

### Pitfall 8: Python / `uv` / `always latest` Dependency & Cross-OS Schema Breakage

**What goes wrong:**
Running `update()` (`uv tool upgrade --all`, `brew upgrade`, `yay -Syu`, `mise upgrade --yes`) under the repo's `always latest` constraint silently upgrades Python to a new minor release (e.g., 3.15+) or upgrades `mempalace`/`chromadb` incompatibly on one OS before the other, breaking `mempalace-mcp` imports (`onnxruntime` / `chroma-hnswlib` missing wheels) or causing HNSW/ChromaDB schema mismatches between macOS and Arch Linux.

**Why it happens:**
- `PROJECT.md` enforces `always latest` (no version pins). `dot_zshrc.tmpl` runs `mise upgrade --yes`, `uv tool upgrade --all`, `brew upgrade`, and `yay -Syu` in `update()`.
- `run_onchange_setup-opencode.sh.tmpl` (line 92 & line 309) **already hit this exact failure mode** with `markitdown-mcp`:
  `// MarkItDown MCP server (pin Python 3.14: onnxruntime/magika lack cp315 wheels).`
- `mempalace v3.12.0` depends on `chromadb >=1.5.4,<2`, `numpy`, `tokenizers`, `huggingface-hub`, and `onnxruntime` (default local embedding runtime). Upstream MemPalace has a history of Python version breakages (Issues #487, #650, #736, `talon#1359` — missing `onnxruntime` wheels on newer Python minors, `chromadb` Pydantic v1 breakage on 3.14, `chroma-hnswlib` source builds failing without MSVC/Xcode headers).
- On Arch Linux, `Pacfile` installs system `python` (which rolls faster than Homebrew/macOS) alongside `uv` and `mise` shims (`~/.local/share/mise/shims`), creating `PATH` ambiguity for `python3` subprocesses spawned by `mempalace` hooks.

**How to avoid:**
- Install `mempalace` via `uv tool install` with an explicit compatibility check / wheel-aware Python selection (matching the `markitdown-mcp` pattern in `run_onchange_setup-opencode.sh.tmpl` when `cp315+` wheels are absent, while warning loudly in `update()` per `PROJECT.md`'s constraint).
- Test `mempalace --version` and a minimal `import chromadb, onnxruntime` smoke check inside `run_onchange_setup-opencode.sh.tmpl` / `update()` so breakage surfaces loudly immediately after upgrade rather than failing silently (`onError: skip`) inside GSD!
- Consider `sqlite_exact` backend or JSONL/markdown source-of-truth rebuildability so a `chromadb` / HNSW schema upgrade across macOS and Arch never traps data inside an unreadable binary index (like `Error deserializing pickle file: unsupported opcode`, Issue #444).

**Warning signs:**
- `uv tool upgrade --all` attempts to compile `chroma-hnswlib` or `onnxruntime` from source (takes minutes, fails on missing C++/Rust/CMake headers).
- `gsd-mempalace-recall` repeatedly prints `MemPalace unavailable at recall time` right after running `update()`.
- `which mempalace` resolves to different Python environments on macOS vs Arch.

**Phase to address:**
Chezmoi, Package & OpenCode/GSD Wiring Phase (`Brewfile`/`Pacfile`/`uv tool` installation + post-upgrade smoke test).

---

### Pitfall 9: OpenCode 30s MCP Startup Timeout, Cold-Start Embedding Downloads & Zscaler TLS Failures

**What goes wrong:**
`mempalace-mcp` fails OpenCode's default 30-second `startup` timeout on first launch (or cold start after cache clear) while importing `chromadb`/`onnxruntime` and downloading HuggingFace embedding weights (~80–400 MB) — or fails SSL verification behind macOS corporate Zscaler VPN — causing OpenCode to silently drop the MCP server for the entire session.

**Why it happens:**
- OpenCode enforces a default `30000ms` (30s) `startup` timeout (`mcp.timeout.startup`) during transport connection and initialization.
- `uvx` cold-starts or first-time HuggingFace model downloads (`all-MiniLM-L6-v2` / `onnxruntime` cache in `~/.cache/chroma/` or `~/.cache/huggingface/`) easily exceed 30 seconds, especially over VPN.
- `dot_zshrc.tmpl` (lines 690–697) explicitly manages `zscaler-start` / `zscaler-kill` on macOS. Python `huggingface-hub` / `requests` inside a `uv` tool venv uses `certifi` rather than macOS Keychain, failing with `CERTIFICATE_VERIFY_FAILED` when Zscaler is active unless pre-cached offline or configured with the system CA bundle.
- Also note OpenCode Issue #54050: MCP child process spawn edge cases when `cwd` is `$HOME` in certain OpenCode 2.x builds.

**How to avoid:**
- Pre-install via `uv tool install` (never `uvx` on every OpenCode startup) AND pre-warm the local embedding model during `run_onchange_setup-opencode.sh.tmpl` / provisioning so runtime MCP startup is offline-ready and fast (<2s).
- Set an explicit `timeout: { startup: 60000 }` on the memory MCP server entry in `opencode.json` if using stdio cold-start, OR run persistent `mempalace serve` hubs so OpenCode's connection handshake is <50ms.
- On macOS with Zscaler, avoid runtime HuggingFace network calls completely once weights are cached (`HF_HUB_OFFLINE=1` after warmup, or verify `SSL_CERT_FILE` / `REQUESTS_CA_BUNDLE` if online model fetch is needed).

**Warning signs:**
- `opencode mcp list` shows `mempalace` in error/timeout state on first open of a session.
- `gsd-mempalace-recall` silently falls back to CLI or stub despite MCP being configured.
- Works when `zscaler-kill` is active, fails with SSL errors when `zscaler-start` is active.

**Phase to address:**
Chezmoi & OpenCode/GSD Wiring Phase (pre-warming + offline model flag + MCP timeout/hub config).

---

### Pitfall 10: Shell Startup `<120ms` Budget Blowout & Cross-Endpoint LLM Data Leakage

**What goes wrong:**
(a) Adding context detection, git probing, Python/MemPalace CLI calls, or `get-secret` to `dot_zshrc.tmpl` blows past the strict `<120ms` shell startup budget (currently ~96ms, leaving only 24ms headroom); AND (b) even with isolated disk stores, work memory gets sent to a personal LLM API key (`GEMINI_API_KEY` via Google AI Studio) or personal memory gets sent through a corporate Vertex AI / LiteLLM proxy (`GOOGLE_CLOUD_PROJECT`).

**Why it happens:**
- `dot_zshrc.tmpl` achieves ~96ms by aggressively eliminating subshells (`_cache_eval`, `mise --shims`, backgrounding `ssh-add`, lazy `get-secret` inside `opencode()`). Spawning even one `python3` or `mempalace` or `git` process synchronously in `.zshrc` or a `chpwd` hook adds 30–150ms per shell start or prompt draw.
- `dot_zshrc.tmpl` currently exports `GOOGLE_CLOUD_PROJECT` and `GOOGLE_CLOUD_LOCATION` globally (lines 257–263) and wraps `opencode()` (lines 745–749) to inject `GEMINI_API_KEY` from `get-secret` globally regardless of whether the session is in `~/projects/work/` or personal repos! Meanwhile `run_onchange_setup-opencode.sh.tmpl` configures both `provider.google` (personal AI Studio key) and `provider.litellm` (Vertex proxy on `localhost:4000`).

**How to avoid:**
- **Zero shell-startup work:** Keep `dot_zshrc.tmpl` completely free of synchronous memory/context detection. Perform context resolution strictly inside a lazy wrapper (`opencode()` or dedicated `oc-work` / `oc-personal` / wrapper binary) invoked only when launching AI tools.
- **Benchmark every shell edit:** Gate any `dot_zshrc.tmpl` change on `hyperfine -N --warmup 3 zsh -i -c exit` staying `<120ms` (with PowerShell parity noted if applicable).
- **Align LLM provider/endpoint policy with context (if required by work policy):** Consider whether `work` sessions should restrict/unset personal `GEMINI_API_KEY` or force approved corporate endpoints (e.g., LiteLLM Vertex), and `personal` sessions should avoid billing/logging to corporate `GOOGLE_CLOUD_PROJECT` — document the explicit policy in the ADR.

**Warning signs:**
- `hyperfine -N --warmup 3 zsh -i -c exit` exceeds `120ms`.
- Prompts lag on `cd` due to a new `chpwd` hook running git/python checks.
- Personal queries hit corporate LiteLLM logs (`~/.local/share/litellm/proxy.log`) or work snippets hit personal Google AI Studio quota.

**Phase to address:**
Architecture & ADR Phase (endpoint boundary policy) + Chezmoi/OpenCode Wiring Phase (lazy wrapper + hyperfine verification).

---

### Pitfall 11: Memory Quality Degradation — Stale KG Facts, 47-Tool Context Bloat, Missing Provenance & Unbounded Growth

**What goes wrong:**
Over a few milestones, the memory store fills with superseded decisions, duplicate chunks, and raw planning noise. `mempalace-mcp` injects **47 tool schemas** into every turn, `MEMORY-RECALL.md` feeds contradicting or unattributed facts into `gsd-planner`, and vector retrieval latency + noise degrade agent quality below having no shared memory at all.

**Why it happens:**
- **47-tool schema tax:** Standard `mempalace-mcp` registers 47 separate MCP tools, consuming thousands of context tokens on every turn. MemPalace's newer `mempalace-light-mcp` (3 tools: `palace_query`, `palace_exec`, `palace_coordinate`) cuts tool schema overhead by `>80–90%`, and OpenCode supports `codemode` as well.
- **Append-only capture without invalidation:** `gsd-mempalace-capture/SKILL.md` explicitly forbids pruning (`DO NOT prune or delete drawers here`) and defers `mempalace_kg_invalidate` + `sync --wing <wing> --apply` to `gsd-mempalace-curator` at `ship:post`. If `/gsd-ship` isn't run (or curator is skipped, as happens frequently for `/gsd-quick` or ad-hoc sessions), obsolete facts (e.g., old Phase 7 Antigravity BYOK config superseded by Phase 11/12) remain `valid_to = null` forever!
- **Missing provenance & indiscriminate mining:** Mining entire repo directories without tight ignore rules indexes `node_modules`, `.planning/spikes/`, lockfiles, and vendored docs; storing summaries without `(wing, project, commit_sha, source_file, valid_from)` leaves planners unable to verify whether a recalled rule still applies.
- **Note on `gsd-mempalace-capture` / `gsd-mempalace-recall` drift:** Notice `~/.claude/skills/gsd-mempalace-recall/SKILL.md` documents `memory_mode` (`augment | kg_backend | replace`), whereas the older spike `032` copy noted only `augment` was wired. Mixing `kg_backend` or `replace` before verifying actual runtime wiring can silently drop `.planning/graphs/` context when the palace has gaps!

**How to avoid:**
- Prefer `mempalace-light-mcp` (3 tools) or OpenCode Code Mode (`codemode: true`) over exposing 47 raw tools to the model.
- Enforce strict provenance metadata (`repo`, `wing`, `source_file`, `commit_sha`, `valid_from`) on every captured drawer/KG fact, and require `MEMORY-RECALL.md` to cite provenance + timestamps so the planner can verify currency against the live repo.
- Run curator invalidation (`mempalace_kg_invalidate`) and wing-scoped pruning (`sync --wing <wing> --apply`) automatically on phase transition or scheduled maintenance — not only if `/gsd-ship` is manually invoked.
- Keep `memory_mode` at `augment` (never `replace`) until recall quality and coverage are empirically validated, so repo-local `.planning/graphs/` (`gsd-graphify`) and `STATE.md` remain authoritative for the active codebase.
- Maintain strict `.mempalaceignore` / mining exclusions (exclude `node_modules`, `.planning/spikes`, `dist`, `.git`, binary files, secrets).

**Warning signs:**
- Context usage jumps noticeably on empty sessions due to 47 MCP tool schemas.
- `MEMORY-RECALL.md` surfaces superseded decisions (e.g., recommending `colima` after `kiri` replaced it, or `antigravity-cli` after its removal).
- `mempalace search` returns identical chunks from multiple archived phases or spike folders.

**Phase to address:**
GSD Integration & Memory Lifecycle Phase + Verification Phase.

---

## Technical Debt Patterns

Shortcuts that seem reasonable but create long-term problems.

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Single palace with `wing: work-*` and `wing: personal-*` | One DB, zero routing wrapper, works out-of-the-box with `mempalace mcp` | Unfiltered searches, `list_wings`, `traverse`, and `find_tunnels` leak work ↔ personal context; one corrupt HNSW index destroys both worlds | **Never** — violates strict physical isolation requirement |
| Setting only `MEMPALACE_PALACE_PATH` with shared `~/.mempalace` | Avoids wrapping `MEMPALACE_CONFIG_DIR` | Shares `known_entities.json`, `config.json`, `tunnels.json`, `hallways.sqlite3`, and `knowledge_graph.sqlite3` across contexts | **Never** |
| Putting both `work` and `personal` palaces in `~/.local/share/mempalace/{work,personal}` | Tidy directory tree | MemPalace stores `tunnels.json` and `hallways.sqlite3` in `dirname(palace_path)` (Issue #2710), silently sharing graph state | **Never** |
| Syncing `~/.local/share/mempalace-*` directly via OneDrive / iCloud / Dropbox / Syncthing | Instant "free" macOS ↔ Arch sync | Corrupts live SQLite WAL + HNSW `.bin` files mid-write; leaks personal data to corporate DLP or work IP to personal cloud | **Never** |
| Defaulting unrecognized directories to `personal` ("fail-open") | Zero friction in new folders | Work repos outside `~/projects/work/` or worktrees in `/tmp` silently write work data to `personal` store | **Never** for writes; only acceptable for read-only opt-in if explicitly warned |
| Hardcoding `memory_mode: "replace"` early | Forces reliance on shared memory | Drops repo-local `gsd-graphify` / `STATE.md` accuracy when palace is stale or offline | **Never** in v3.0 MVP — stick to `augment` |
| Registering full 47-tool `mempalace-mcp` instead of 3-tool `mempalace-light-mcp` | Zero config change from upstream tutorials | Wastes >80–90% more schema context tokens per turn and increases accidental cross-wing tool calls | Only during initial spike/debugging |
| Relying on `onError: skip` without surfacing degradation | Never blocks GSD phases | Silent auth/wheel/DB failures go unnoticed for weeks; user thinks memory is active when it's dead | Acceptable in phase hooks **only** if a visible one-line status + health check reports failures |

---

## Integration Gotchas

Common mistakes when connecting to external services and local tools in this stack.

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| **MemPalace (`v3.12+`)** | Passing `--palace` or `MEMPALACE_PALACE_PATH` alone and assuming full isolation | Set **both** `MEMPALACE_CONFIG_DIR` and `palace_path` in separate parent directories (e.g., `~/.config/mempalace-{ctx}` + `~/.local/share/mempalace-{ctx}/palace`), and remove any legacy `~/.mempalace` |
| **MemPalace CLI vs MCP** | Running `mempalace mine` (CLI) while `mempalace-mcp` (stdio) holds the same ChromaDB open | Run a single-writer `mempalace serve` hub per context (stdio proxies forward to it automatically in v3.7+), or route all writes through one daemon |
| **OpenCode `opencode.json`** | Manually running `opencode mcp add` or placing files in `~/.config/opencode/gsd-*` | Manage MCP config inside `run_onchange_setup-opencode.sh.tmpl` (which rewrites `opencode.json` and wipes `$OC_CONFIG/gsd-*`); keep custom scripts outside wiped globs |
| **OpenCode MCP Pooling** | Enabling `pool: true` on a single `mempalace` entry with `cwd: "~"` | Use distinct server keys / `environment` vars (or per-context launchers/hubs) so OpenCode's `McpPool` never shares one process across `work` and `personal` |
| **GSD `gsd-mempalace-capture`** | Assuming `mempalace mine --wing X --room Y` works | `mempalace mine` has **no `--room` flag** (`detect_room()` reads folder path segments via `mempalace.yaml`); stage under `<room>/<phase-id>/` as the skill notes, and ensure `.planning/.mempalace-stage/` is gitignored |
| **GSD `gsd-graphify` vs MemPalace KG** | Treating `.planning/graphs/graph.json` and MemPalace `knowledge_graph.sqlite3` as synced automatically | They are separate stores: `gsd-graphify` is repo-local code AST/structure; MemPalace KG is cross-project temporal facts (`valid_from`/`valid_to`) |
| **`uv` + `always latest` + Python 3.15** | Running `uv tool install mempalace` unguarded on bleeding-edge Python | Check `onnxruntime`/`chromadb` wheel availability (same pattern as `--python 3.14` for `markitdown-mcp` in `run_onchange_setup-opencode.sh.tmpl`) and run an import smoke test in `update()` |
| **macOS Zscaler + HuggingFace** | Letting `mempalace-mcp` download embedding models on first OpenCode launch | Pre-warm embedding weights during setup (`chezmoi apply`) and set offline env (`HF_HUB_OFFLINE=1`) or `SSL_CERT_FILE` for Zscaler |
| **Bitbucket / Git `includeIf`** | Matching only `~/projects/work/` string prefix without checking `gitdir`/`realpath` or `work_email` | Align classifier with `dot_gitconfig.tmpl` (`gitdir:~/projects/work/`), resolve `realpath`, and cross-check `git config user.email` against `work_email` to fail closed on mismatch |

---

## Performance Traps

Patterns that work at small scale but fail as usage grows.

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| Synchronous context/memory checks in `dot_zshrc.tmpl` | Terminal open lags >120ms; `hyperfine` fails budget | Keep `.zshrc` untouched; do context resolution lazily inside `opencode()` wrapper or MCP launcher | Immediately (1st check adds ~30–100ms, blowing 24ms headroom) |
| Spawning unpooled `mempalace-mcp` per OpenCode directory/worktree | Multiple Python + ONNX + ChromaDB RSS footprints (~300–600 MB each); OOM/swap pressure; HNSW corruption | Single-writer `mempalace serve` hub per context (`work` hub, `personal` hub) or OpenCode `pool: true` scoped strictly per context | At 3–5 concurrent sessions/worktrees |
| Registering both `work` and `personal` MCP servers globally | Every OpenCode session pays 2x Python/ONNX cold-start (~4–15s) and 2x memory | Attach only the active context's memory MCP to the session | Immediately on every session launch |
| Mining uncurated repos/spikes into ChromaDB | `mempalace_search` slows down, HNSW index balloons and risks pickle/reader errors (Issue #444) | Restrict capture to distilled GSD artifacts (`CONTEXT.md`, `PLAN.md`, `SUMMARY.md`, `learnings`) + strict `.mempalaceignore` | >3,000 files / >10k–30k drawers |
| Injecting full 47-tool MCP catalog + large `MEMORY-RECALL.md` | High per-turn input token cost; model ignores repo code in favor of bloated recall | Use `mempalace-light-mcp` (3 tools) and cap `MEMORY-RECALL.md` to top-K distilled bullets with provenance | After ~5–10 captured phases per wing |
| `PersistentClient` mtime cache thrashing (TribalScale 2026) | Every write triggers full HNSW index reload from disk in peer processes | Single-writer HTTP hub (`mempalace serve`) eliminates peer `PersistentClient` reloads | At >5k–10k vectors under concurrent sessions |

---

## Security Mistakes

Domain-specific security issues beyond general web security.

| Mistake | Risk | Prevention |
|---------|------|------------|
| **Cross-context prompt exfiltration** (work memory injected in a session hitting personal `GEMINI_API_KEY`, or personal data hitting corporate Vertex/LiteLLM) | Employer IP/NDA breach or personal privacy exposure in corporate logs | Enforce context-to-endpoint alignment (or explicit policy gate) alongside context-to-palace routing; never expose both palaces in one session |
| **Capturing secrets/credentials from `.planning/` or session transcripts** | Passwords, tokens, or `get-secret` outputs persisted verbatim in ChromaDB / KG | Never mine `.env`, `*.key`, `~/.config/chezmoi/chezmoi.toml`, or raw shell transcripts; apply secret-redaction filter before `add_drawer` / `mine` |
| **Committing memory artifacts to public `dotfiles` repo** | Public exposure of work/personal decisions, internal URLs, or entity registries | Add `.mempalace*`, `.planning/.mempalace-stage/`, `MEMORY-RECALL.md`, `*.sqlite3*`, `mempalace.yaml` to `.gitignore` and `~/.gitignore_global`; add pre-commit secret/DB guard |
| **Unauthenticated/LAN-bound `mempalace serve` HTTP hub** | Local network peers can query/write private work or personal memory | Bind strictly to `127.0.0.1` (matching `litellm` Phase 10 SEC-02 hardening), use bearer token auth, and set `0700`/`0600` permissions (`private_`) |
| **Syncing work memory to personal cloud or personal memory to corporate OneDrive** | Employer DLP flags personal data, or company data lands on unauthorized personal cloud | Store live DBs locally only (`0700`); use separate context-appropriate channels for any encrypted/curated cross-machine sync |
| **Cross-context `session.move` or worktree reuse** | `tools.opencode.session.move` moves from personal repo to `~/projects/work/` while keeping old session history + MCP server | Block or warn loudly on cross-context `cd`/`session.move`; require fresh session start when crossing `work` ↔ `personal` |

---

## UX Pitfalls

Common user experience mistakes in this domain.

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| **Silent fallback on error (`onError: skip`) with zero visibility** | User assumes cross-project recall is working for weeks when `mempalace-mcp` is broken (e.g., after a Python upgrade) | Print a crisp single-line status (`Memory: work (active)` vs `Memory: DEGRADED (<reason>)`) at recall/capture and in a `memory-status` / health check |
| **Friction-heavy manual context switching** | User forgets to switch flags (`--profile work`) and pollutes personal store or disables memory entirely | Automatic deterministic routing from `~/projects/work/` + `git config user.email`, requiring zero flags in normal workflow |
| **Ambiguous wing naming (`basename` collisions)** | Two different repos named `infra` or `api` collide inside the same palace | Derive wing deterministically from `config.project_code` or `<context>/<org>-<repo>` (or repo remote slug), not bare directory basename |
| **Surprise `chezmoi apply` overwrites** | User tests a change in `opencode.json` or `~/.claude/skills/`, runs `chezmoi apply`, and loses it silently | Keep all config in chezmoi templates/scripts, document the single source of truth in `docs/`, and validate with `chezmoi diff` |
| **Stale `MEMORY-RECALL.md` overriding fresh user intent** | Planner argues for deprecated patterns (e.g., Colima instead of Kiri, or old Gemini CLI) | Include `valid_from` dates and source commit/file in `MEMORY-RECALL.md`; instruct planner that live repo files always override older memory |

---

## "Looks Done But Isn't" Checklist

- [ ] **Physical isolation verified:** `work` and `personal` have separate `MEMPALACE_CONFIG_DIR`, separate `palace_path` in **different parent directories** (no shared `tunnels.json` / `hallways.sqlite3`), and no legacy `~/.mempalace/` directory exists.
- [ ] **Negative leak test passes:** Filing a canary token (`WORK_CANARY_XYZ`) in `~/projects/work/test-repo` is **unretrievable** via `mempalace_search`, `mempalace_traverse`, `mempalace_list_wings`, `mempalace_kg_query`, and `gsd-mempalace-recall` from a personal repo (and vice versa).
- [ ] **Fail-closed routing verified:** Opening OpenCode in `/tmp/random-dir` or a symlinked work repo with `work_email` does **not** write to the `personal` palace.
- [ ] **Concurrency verified:** Two simultaneous OpenCode sessions in `~/projects/work/repo-a` and `~/projects/work/repo-b` plus a `gsd-mempalace-capture` run do not corrupt HNSW/FTS5 or raise `MineAlreadyRunning`.
- [ ] **Shell startup budget intact:** `hyperfine -N --warmup 3 zsh -i -c exit` remains `<120ms` after all chezmoi changes.
- [ ] **Network bind & permissions verified:** Any local memory daemon/hub binds `127.0.0.1` only (`lsof -iTCP`), requires auth or local socket, and stores files with `0700`/`0600` permissions.
- [ ] **Git & cloud-sync safety verified:** `dotfiles/.gitignore` and global gitignore exclude `.mempalace*`, `.planning/.mempalace-stage/`, `MEMORY-RECALL.md`, and `*.sqlite3*`; no live DB resides in OneDrive/iCloud/Dropbox/Syncthing.
- [ ] **Re-provisioning idempotency verified:** Running `chezmoi apply` twice in a row (including after touching `AGENTS.md` to trigger `run_onchange_setup-opencode.sh.tmpl`) preserves OpenCode memory wiring and GSD skills on both macOS and Arch Linux.
- [ ] **Upgrade resilience verified:** `update()` (`uv tool upgrade --all` / `brew` / `yay`) leaves `mempalace` importable and runnable without breaking on bleeding-edge Python.

---

## Recovery Strategies

When pitfalls occur despite prevention, how to recover.

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| **Cross-context contamination (work snippet filed into personal palace)** | MEDIUM | 1. Identify leaked drawers via `mempalace search "<term>"` and KG facts via `mempalace kg query`.<br>2. Delete contaminated drawers (`mempalace_delete_drawer`) and KG triples, **plus** check `known_entities.json` and `tunnels.json`.<br>3. Because ChromaDB HNSW deletions can leave ghost vectors or stale segments, export clean wings/drawers and rebuild a fresh personal palace if sensitive data leaked. |
| **ChromaDB HNSW / FTS5 corruption (`malformed inverted index` / `Quarantined HNSW`)** | LOW–MEDIUM | 1. Stop all `mempalace-mcp` / `mempalace serve` processes (`pkill -f mempalace`).<br>2. Back up the palace directory.<br>3. Run `mempalace repair --palace <path>`; if unrecoverable (Issue #444 / #1581), recreate palace from clean exports or re-mine GSD `.planning/` artifacts across repos (`mempalace mine` is idempotent on verbatim phase artifacts). |
| **Accidental commit of memory/stage files to `dotfiles` git history** | HIGH | 1. Immediately run `git-filter-repo` (already in `Brewfile` & `Pacfile`!) to scrub files from git history.<br>2. Force-push rewritten history.<br>3. Rotate any secrets/tokens that appeared in scrubbed content and add paths to `.gitignore`. |
| **Python / `uv` upgrade breaks `mempalace` (`onnxruntime` / `chromadb` missing wheel)** | LOW | 1. Pin `uv tool install --python 3.14 mempalace` (or last wheel-supported minor, matching `markitdown-mcp` in `run_onchange_setup-opencode.sh.tmpl`).<br>2. Verify with `mempalace --version` and `gsd-mempalace-recall` smoke test. |
| **`run_onchange_setup-opencode.sh.tmpl` wiped custom OpenCode MCP / GSD state** | LOW | 1. Move custom wiring into `run_onchange_setup-opencode.sh.tmpl` and tracked chezmoi templates.<br>2. Run `chezmoi apply` to restore deterministic state. |

---

## Pitfall-to-Phase Mapping

How roadmap phases should address these pitfalls.

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| 1. Wing-only isolation leakage | Phase A: Architecture & ADR | ADR mandates dual physical palaces (`work` vs `personal`); canary test planned |
| 2. Global/parent-dir state leakage (`known_entities`, `tunnels`, `KG`) | Phase B: Core Isolation & Routing | Inspect both `MEMPALACE_CONFIG_DIR` trees; assert zero writes to `~/.mempalace` and separate parent dirs |
| 3. Global MCP registration, pooling & eager dual-spawn | Phase C: Chezmoi, OpenCode & GSD Wiring | `opencode mcp list` in work vs personal repo shows only 1 matching memory server; pool keys differ |
| 4. Concurrent writers corrupting HNSW / FTS5 | Phase A (ADR) + Phase C (Hub/Daemon Wiring) | Multi-session + `gsd-mempalace-capture` stress test completes with zero errors or row drift |
| 5. `run_onchange_setup-opencode.sh.tmpl` clobbering config/GSD | Phase C: Chezmoi, OpenCode & GSD Wiring | Two consecutive `chezmoi apply` runs preserve `opencode.json` memory MCP + GSD skills |
| 6. Fail-open routing mismatches (symlinks, worktrees, `gitconfig`) | Phase B: Core Isolation & Routing | Automated routing test suite covers `~/projects/work/`, symlinks, `/tmp`, worktrees, and email mismatch |
| 7. Public `dotfiles` git leak & cloud sync DB corruption/DLP | Phase A (Sync ADR) + Phase B (Ignores & Guards) | `git status` clean with active staging; pre-commit blocks `.sqlite3`/stage files; DBs outside OneDrive/iCloud |
| 8. `always latest` Python/`uv` wheel & schema breakage | Phase C (Install/Upgrade) + Phase D (Cross-OS Parity) | Clean install + `update()` smoke test passes on both macOS and Arch Linux |
| 9. 30s MCP startup timeout & Zscaler TLS failure | Phase C: Chezmoi, OpenCode & GSD Wiring | Cold-start MCP handshake completes <5s offline (`HF_HUB_OFFLINE=1` / pre-warmed cache) |
| 10. Shell `<120ms` budget & LLM endpoint cross-bleed | Phase A (Endpoint Policy) + Phase D (Verification) | `hyperfine -N --warmup 3 zsh -i -c exit` <120ms; work vs personal endpoint policy verified |
| 11. Stale KG facts, 47-tool bloat & missing provenance | Phase C (GSD Lifecycle) + Phase D (Verification) | 3-tool `mempalace-light-mcp` active; `MEMORY-RECALL.md` cites provenance & `valid_from`; curator invalidates superseded facts |

---

## Sources

- **Local Repository & GSD Skills:**
  - `.planning/PROJECT.md`, `.planning/STATE.md`, `.planning/ROADMAP.md`
  - `run_onchange_setup-opencode.sh.tmpl`, `run_onchange_install-packages.sh.tmpl`, `dot_zshrc.tmpl`, `dot_gitconfig.tmpl`, `dot_gitconfig-work.tmpl`, `.chezmoi.toml.tmpl`, `.chezmoiignore`, `.gitignore`, `Brewfile`, `Pacfile`
  - `~/.claude/skills/gsd-mempalace-capture/SKILL.md`, `~/.claude/skills/gsd-mempalace-recall/SKILL.md`, `~/.claude/skills/gsd-graphify/SKILL.md`
- **MemPalace Upstream Issues, PRs & Docs (2026):**
  - [MemPalace Discussion #1220: Per-palace isolation when running multiple palaces on one machine](https://github.com/MemPalace/mempalace/discussions/1220)
  - [MemPalace Issue #2710: `hallways.json` and `tunnels.json` live in the palace's parent directory](https://github.com/MemPalace/mempalace/issues/2710)
  - [MemPalace PR #148 & Release v3.12.0: XDG support & KG path selection rules](https://github.com/MemPalace/mempalace/releases)
  - [MemPalace Issue #444: Global palace single point of failure & HNSW pickle deserialization corruption](https://github.com/milla-jovovich/mempalace/issues/444)
  - [MemPalace Issue #1581: HNSW corruption from concurrent ChromaDB clients within single session](https://github.com/MemPalace/mempalace/issues/1581)
  - [MemPalace Issue #1799 & #1818: Concurrent MCP/mine writers corrupting FTS5 and HNSW indexes](https://github.com/MemPalace/mempalace/issues/1799)
  - [MemPalace Issue #1497 & #1646: Single-writer HTTP hub (`mempalace serve`) and `mempalace daemon`](https://github.com/MemPalace/mempalace/issues/1646)
  - [MemPalace Lightweight MCP Server Guide (`mempalace-light-mcp`, 3-tool surface)](https://github.com/MemPalace/mempalace/blob/develop/website/guide/lightweight-mcp.md)
  - [TribalScale (2026-04-17): How MemPalace Exposed Two Concurrency Bugs Across SQLite and ChromaDB](https://www.tribalscale.com/insights/how-mempalace-exposed-two-concurrency-bugs-across-sqlite-and-chromadb)
  - [MemPalace Python 3.13/3.14 & `onnxruntime` wheel issues (#736, #1010, talon#1359)](https://github.com/MemPalace/mempalace/pull/1010)
- **OpenCode 2.x MCP Docs & Issues (2026):**
  - [OpenCode MCP Servers Documentation (timeouts, `pool`, `cwd`, `codemode`)](https://opencode.ai/docs/mcp-servers/)
  - [OpenCode Issue #51003 & PR #65625: Global stdio MCP process multiplication and `pool` defaults](https://github.com/anomalyco/opencode/pull/65625)
  - [OpenCode Issue #53028: Eager MCP server startup vs on-demand spawning](https://github.com/anomalyco/opencode/issues/53028)

---
*Pitfalls research for: Cross-project shared memory (work/personal) in OpenCode + GSD + chezmoi dotfiles*
*Researched: 2026-12-14*
