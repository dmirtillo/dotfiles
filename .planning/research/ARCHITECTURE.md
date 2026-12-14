# Architecture Research

**Domain:** Cross-Project Shared Memory (Work / Personal Isolation) for OpenCode & GSD via Chezmoi
**Researched:** 2026-12-14
**Confidence:** HIGH

## Standard Architecture

### System Overview

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                         Workspace & Invocation Layer                         │
├──────────────────────────────────────────────────────────────────────────────┤
│  Work Trees (~/projects/<org>/..., ~/projects/tasks -> OneDrive)             │
│  Personal Trees (~/projects/software/..., ~/projects/3d print/...)           │
│  Unclassified Paths (/tmp, ~, new folders)                                   │
└──────────────┬───────────────────────────────┬───────────────────────────────┘
               │                               │
               ▼ (OpenCode dir-walk config)    ▼ (Bash / GSD CLI shim)
┌──────────────────────────────────────────────────────────────────────────────┐
│                     Context Routing & Fail-Closed Boundary                   │
├──────────────────────────────────────────────────────────────────────────────┤
│  ┌────────────────────────────────────┐  ┌────────────────────────────────┐  │
│  │ Per-Root .opencode/opencode.jsonc  │  │ ~/.local/bin/mempalace-ctx     │  │
│  │ (outside git repos, inherited down)│  │ (canonical realpath + git      │  │
│  │  • selects context: work|personal  │  │  remote cross-check; fail      │  │
│  │  • injects scoped MCP server args  │  │  closed if ambiguous/mismatch) │  │
│  │  • toggles work-only cloud MCPs    │  └───────────────┬────────────────┘  │
│  └──────────────────┬─────────────────┘                  │                   │
└─────────────────────┼────────────────────────────────────┼───────────────────┘
                      │ (strictly one-way per session/dir) │
          ┌───────────┴──────────┐             ┌───────────┴──────────┐
          ▼                      ▼             ▼                      ▼
┌──────────────────────┐ ┌──────────────────────┐
│   WORK MEMORY STORE  │ │ PERSONAL MEMORY STORE│
│  ~/.local/share/     │ │  ~/.local/share/     │
│  opencode-memory/    │ │  opencode-memory/    │
│  work/  (0700)       │ │  personal/  (0700)   │
│  ├─ palace/ (Chroma  │ │  ├─ palace/ (Chroma  │
│  │   + KG + SQLite)  │ │  │   + KG + SQLite)  │
│  ├─ config.json      │ │  ├─ config.json      │
│  └─ identity.txt     │ │  └─ identity.txt     │
└──────────────────────┘ └──────────────────────┘
          ▲                                    ▲
          │ (GSD capability hooks:             │
          │  discuss:pre/post, plan:pre/post,  │
          │  execute:wave:post, verify:post,   │
          │  ship:post via gsd-mempalace-*)    │
┌─────────┴────────────────────────────────────┴───────────────────────────────┐
│              Chezmoi Dotfiles Layer (Public Repo: zero work data)            │
├──────────────────────────────────────────────────────────────────────────────┤
│  .chezmoi.toml.tmpl (local prompts: work_project_dirs, work_git_domains)     │
│  run_onchange_setup-opencode.sh.tmpl (global opencode.json, fail-closed MCP) │
│  private_dot_config/private_opencode/memory-contexts.json.tmpl (0600 local)  │
└──────────────────────────────────────────────────────────────────────────────┘
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| **Physical Memory Stores** | Physically separate vector DB (`chroma.sqlite3` + HNSW), temporal knowledge graph, logstream SQLite, `config.json`, and `identity.txt` per profile | Separate directories under `~/.local/share/opencode-memory/{work,personal}/` (no shared `~/.mempalace/palace`) |
| **Chezmoi Context Manifest** | Stores machine-local `work` vs `personal` directory roots and git remote domain rules without committing employer/client names to public git | `.chezmoi.toml.tmpl` prompts (`work_project_dirs`, `work_git_domains`) rendering `~/.config/opencode/memory-contexts.json` (`0600`) |
| **OpenCode Config Hierarchy** | Routes MCP tools (`mcp.servers.mempalace`) and cloud MCPs (`gcp-cost`, `aws-pricing`) per workspace root in a shared-server-safe way | Global `~/.config/opencode/opencode.json` disables `mempalace` by default; context-root `.opencode/opencode.jsonc` enables the matching palace with `pool: false` |
| **CLI Isolation Shim** | Enforces the same physical boundary when GSD skills or humans run `mempalace` via Bash (`wake-up`, `search`, `mine`, `sync`) | `~/.local/bin/mempalace` wrapper resolving `realpath` + git remote against `memory-contexts.json` and injecting `--palace` / `MEMPALACE_PALACE_PATH` (fail-closed) |
| **GSD Memory Integration** | Automated phase-boundary recall and capture (`CONTEXT.md`, `PLAN.md`, `SUMMARY.md`, `problems`, diary, KG mirror) | Native GSD `mempalace` capability (`gsd-mempalace-recall`, `gsd-mempalace-capture`, `gsd-mempalace-curator`) + repo-local `.planning/graphs/` (`graphify`) |
| **Repo-Local Graphify** | Codebase AST/structural graph scoped strictly to a single repo | `.planning/graphs/` inside each repository (never shared across contexts) |

---

## Recommended Project Structure

### Chezmoi Source Repository (`~/projects/software/dotfiles/`)

```
dotfiles/
├── .chezmoi.toml.tmpl                           # Add work_project_dirs, personal_project_dirs, work_git_domains prompts
├── .chezmoiignore                               # Keep .planning, .opencode, opencode.json, memory-contexts ignored appropriately
├── dot_gitconfig.tmpl                           # Fix includeIf gitdir rules to match actual work paths (not only ~/projects/work/)
├── dot_zshrc.tmpl                               # Keep 0ms startup impact; narrow OFFICECLI_SKIP_UPDATE to Linux
├── Brewfile / Pacfile                           # Ensure uv/pipx + mempalace runtime dependencies (no version pins)
├── run_onchange_install-packages.sh.tmpl        # Install/upgrade mempalace via uv tool (always latest)
├── run_onchange_setup-opencode.sh.tmpl          # Generate V2-compliant ~/.config/opencode/opencode.json + root .opencode/opencode.jsonc files
├── dot_local/bin/
│   └── executable_mempalace-ctx                 # Context resolver + fail-closed CLI/MCP launcher (POSIX)
└── private_dot_config/
    ├── powershell/
    │   ├── Microsoft.PowerShell_profile.ps1.tmpl  # Remove global OFFICECLI_SKIP_UPDATE
    │   └── profile.linux.ps1.tmpl                 # Place OFFICECLI_SKIP_UPDATE here (Linux-only)
    └── private_opencode/
        ├── AGENTS.md                            # Profile-neutral global instructions (zero client/work data)
        └── memory-contexts.json.tmpl            # Rendered to ~/.config/opencode/memory-contexts.json (0600, untracked in public git)
```

### Deployed Runtime Filesystem Layout (`$HOME`)

```
~/
├── .config/
│   ├── chezmoi/chezmoi.toml                     # Local machine answers (contains work_project_dirs, work_git_domains)
│   └── opencode/
│       ├── opencode.json                        # Global OpenCode V2 config: mempalace disabled by default (fail-closed)
│       ├── memory-contexts.json                 # 0600 routing table generated from chezmoi data
│       └── AGENTS.md                            # Global profile-neutral instructions
├── .local/
│   ├── bin/
│   │   ├── mempalace-ctx                        # Deterministic context resolver (work | personal | error)
│   │   └── mempalace                            # Shim shadowing/wrapping real mempalace binary -> enforces --palace
│   └── share/
│       └── opencode-memory/                     # Physically isolated memory root (outside ~/projects/ and dotfiles)
│           ├── work/                            # chmod 0700
│           │   ├── palace/                      # Work ChromaDB + SQLite KG + logstream
│           │   ├── config.json                  # Work MemPalace config (palace_path -> this dir)
│           │   └── identity.txt                 # Work-context identity (Layer 0)
│           └── personal/                        # chmod 0700
│               ├── palace/                      # Personal ChromaDB + SQLite KG + logstream
│               ├── config.json                  # Personal MemPalace config
│               └── identity.txt                 # Personal-context identity (Layer 0)
└── projects/                                    # Observed existing flat layout (no forced directory move required)
    ├── <work-org-a>/
    │   ├── .opencode/opencode.jsonc             # Deployed by setup script (outside git repos) -> work palace + work cloud MCPs
    │   └── <client-repo>/.git
    ├── <work-org-b>/
    │   ├── .opencode/opencode.jsonc             # Deployed by setup script -> work palace
    │   └── <client-repo>/.git
    ├── tasks -> ~/Library/CloudStorage/.../tasks # Symlinked work folder (canonical realpath also mapped in memory-contexts.json)
    └── software/
        ├── .opencode/opencode.jsonc             # Deployed by setup script -> personal palace (work cloud MCPs disabled)
        └── dotfiles/.git                        # Public personal repo (has its own .planning/graphs/, never touches work palace)
```

### Structure Rationale

- **`~/.local/share/opencode-memory/{work,personal}/` instead of `~/.mempalace/palace`:** MemPalace's default `~/.mempalace/palace` is a single ChromaDB + SQLite database where `--wing` is only a logical metadata tag. Leaving `~/.mempalace/palace` uninitialized/unused guarantees an unrouted CLI or MCP call cannot silently read or pollute a mixed store.
- **Root-level `.opencode/opencode.jsonc` above git repositories:** Observed repositories live 2 levels deep (`~/projects/<org>/<repo>/`). Placing `.opencode/opencode.jsonc` at the context root (`~/projects/<org>/.opencode/opencode.jsonc`) keeps it outside every `.git` working tree (zero risk of committing personal machine config into client repos) while OpenCode's upward/root-down config discovery automatically applies it to all nested repos and non-git directories.
- **Local `chezmoi.toml` data for work path/domain lists:** `.planning/` and templates in `~/projects/software/dotfiles/` are pushed to a public GitHub repo. Keeping actual employer/client folder names and internal git domains in `~/.config/chezmoi/chezmoi.toml` (just like `work_email`, `gcloud_project`, `aws_profile`) preserves zero-leakage hygiene in git history.

---

## Architectural Patterns

### Pattern 1: Separate Physical Palaces Over Logical Wings

**What:** Run two completely independent MemPalace storage directories (`~/.local/share/opencode-memory/work/palace` and `~/.local/share/opencode-memory/personal/palace`) instead of one palace with `work/*` and `personal/*` wings.
**When to use:** Always when `work` and `personal` confidentiality boundaries must hold under tool bugs, un-flagged searches, or curator automation.
**Trade-offs:**
- (+) Physical file isolation (`0700` per store); impossible for `mempalace search` (without `--wing`) or `gsd-mempalace-curator`'s `cross_project_tunnels` (`mempalace_find_tunnels`) to bridge or leak across contexts.
- (+) Independent backup, retention, encryption, and deletion (e.g., wiping `work/` when offboarding a client without touching `personal/`).
- (-) Cannot query both palaces in one call (which is an explicit security goal, not a limitation).

### Pattern 2: OpenCode Directory-Walk Config + `pool: false` (Shared-Server Safe)

**What:** Configure OpenCode V2 per-context MCP routing via inherited `.opencode/opencode.jsonc` files rather than shell environment variables in `opencode()`.
**When to use:** Whenever OpenCode runs its default shared background service (`opencode service`) across multiple open terminal tabs/projects simultaneously.
**Trade-offs:**
- (+) OpenCode's background service evaluates config per workspace directory (lowest -> highest: `~/.config/opencode/opencode.json` -> direct `opencode.json(c)` -> `.opencode/opencode.json(c)`). A `work` tab and a `personal` tab running concurrently on the same OpenCode daemon stay strictly isolated.
- (+) In OpenCode V2, local MCP servers run once per directory by default (`pool: false`). Setting `"pool": false` explicitly prevents connection sharing across directories, and global `opencode.json` sets `"disabled": true` on `mcp.servers.mempalace` so unmapped directories fail closed.
- (+) Also enables scoping work-only MCPs (`gcp-cost`, `aws-pricing`) out of personal projects by disabling them globally or in personal roots and enabling them only in work roots.
- (-) Requires `run_onchange_setup-opencode.sh.tmpl` to render `.opencode/opencode.jsonc` at each configured context root (automated on `chezmoi apply`).

**Example (`~/projects/<work-org>/.opencode/opencode.jsonc`):**
```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "mempalace": {
        "type": "local",
        "disabled": false,
        "pool": false,
        "command": [
          "/Users/<user>/.local/bin/mempalace-ctx",
          "mcp",
          "--expect-context", "work"
        ],
        "environment": {
          "MEMPALACE_PALACE_PATH": "/Users/<user>/.local/share/opencode-memory/work/palace",
          "MEMPALACE_CONFIG_DIR": "/Users/<user>/.local/share/opencode-memory/work"
        }
      }
    }
  }
}
```
*(Note: `mempalace-ctx mcp --expect-context work` re-verifies `$PWD` against git remote and `memory-contexts.json` at MCP startup before `exec`ing `mempalace.mcp_server --palace ...`, refusing to start if a personal repo is opened inside a work folder or vice versa.)*

### Pattern 3: Fail-Closed Deterministic Context Resolution with Git-Remote Cross-Check

**What:** Resolve `work` vs `personal` deterministically from canonical filesystem path (`realpath`) AND git `origin` remote URL, failing closed on any conflict or unmapped directory.
**When to use:** On every CLI invocation (`mempalace` shim used by `gsd-mempalace-recall`, `gsd-mempalace-capture`, `gsd-mempalace-curator`) and every MCP server launch (`mempalace-ctx`).

**Resolution precedence & invariant:**
1. Canonicalize `cwd` via `realpath` (critical because `~/projects/tasks` is a symlink into CloudStorage/OneDrive outside `~/projects/`).
2. Match canonical path against `work.roots` and `personal.roots` in `~/.config/opencode/memory-contexts.json`.
3. If inside a git repository (`git rev-parse --show-toplevel`), inspect `git remote -v` host/org patterns against `work.git_domains` and `personal.git_domains`.
4. **Conflict / Ambiguity Rule (Fail-Closed):**
   - Path matches `work` AND remote matches `personal` (or vice versa) → **HARD ERROR (exit 2)**; never guess or fall back.
   - Path matches neither `work` nor `personal` → **HARD ERROR (exit 2)** unless an explicit `.planning/config.json` `memory_context` matches an allowed non-ambiguous remote; otherwise refuse to open any palace.
   - Because GSD's `mempalace` hooks all specify `onError: skip`, a fail-closed exit cleanly degrades to repo-local `.planning/` + `.planning/graphs/` without crashing the GSD workflow and without leaking data.

### Pattern 4: Zero-Overhead Shell Integration (Respecting <120ms Zsh Budget)

**What:** Keep `.zshrc` / PowerShell profile startup free of Python/Node/MemPalace calls.
**When to use:** Always (current shell startup is ~96ms against a hard <120ms budget).
**Trade-offs:**
- (+) Context routing runs lazily inside `mempalace-ctx` / `~/.local/bin/mempalace` only when OpenCode spawns the MCP server or GSD executes a memory skill (0ms zsh startup overhead).
- (+) Optional `direnv` (already installed in `Brewfile` and `Pacfile`) can export `MEMPALACE_PALACE_PATH` if desired, or `mempalace` shim handles it directly without even needing `.envrc` files in client trees.

---

## Data Flow

### Memory Recall & Capture Flow (GSD + OpenCode)

```
User launches `opencode` in ~/projects/<work-org>/<client-repo>/
    ↓
OpenCode service walks directory tree:
  ~/.config/opencode/opencode.json (mempalace: disabled)
    → ~/projects/<work-org>/.opencode/opencode.jsonc (mempalace: work, pool: false)
    ↓
OpenCode starts local MCP: `mempalace-ctx mcp --expect-context work`
  ├─ Checks realpath(cwd) ∈ work.roots
  ├─ Checks git remote ∉ personal.git_domains
  └─ Execs mempalace-mcp --palace ~/.local/share/opencode-memory/work/palace
    ↓
GSD Phase Lifecycle (when .planning/config.json has mempalace.enabled: true):
  discuss:pre  ──► mempalace_search(wing=<project>)          [read-only, onError: skip]
  discuss:post ──► gsd-mempalace-capture (CONTEXT.md → decisions room + KG)
  plan:pre     ──► gsd-mempalace-recall  → repo-local MEMORY-RECALL.md
  plan:post    ──► gsd-mempalace-capture (PLAN.md → planning room)
  wave:post    ──► capture-problems      (confirmed bugs → problems room + KG)
  verify:post  ──► gsd-mempalace-capture (SUMMARY.md → milestones room + KG)
  ship:post    ──► gsd-mempalace-curator (diary + wing-scoped prune + work-only tunnels)
```

### Key Data Flows & Boundary Guarantees

1. **Cross-Project Recall inside a Single Context:** Multiple repos under `~/projects/<work-org>/` write to separate wings inside `~/.local/share/opencode-memory/work/palace`. With `mempalace.cross_project_tunnels: true` (for `work` only or `personal` only), `gsd-mempalace-curator` can link patterns across work projects (or across personal projects) while physically incapable of seeing the other profile.
2. **Repo-Local vs Cross-Project State:** `.planning/graphs/` (`graphify`) and `MEMORY-RECALL.md` stay inside the repo's `.planning/` directory. Staging artifacts (`.planning/.mempalace-stage/`) must be gitignored locally so raw mined copies aren't committed to client or personal repos.
3. **OpenCode Session DB Boundary (Important Caveat):** OpenCode's own session database lives globally at `~/.local/share/opencode/opencode.db` (verified via `opencode debug paths`). That SQLite DB holds conversation transcripts across directories unless `XDG_DATA_HOME` is separated per profile (e.g., an optional `opencode-work` / `opencode-personal` wrapper if transcript-level isolation is also desired later). The shared memory architecture must document this distinction explicitly so users know MemPalace isolation protects cross-project memory/KG while `opencode.db` remains OpenCode's single-user session log unless `XDG_DATA_HOME` is split.

---

## Scaling Considerations

| Scale | Architecture Adjustments |
|-------|--------------------------|
| **Single machine, 2 contexts (macOS primary)** | Embedded ChromaDB (`chroma` backend) per store (`work/palace`, `personal/palace`) + `minilm` ONNX CPU embeddings. Zero daemon overhead, <1s wake-up/search. |
| **Multi-machine sync (macOS ↔ Arch Linux)** | Keep `work` and `personal` sync channels strictly separate: sync `personal/` via private encrypted backup or personal Syncthing/restic; sync `work/` ONLY via company-approved storage or keep machine-local (`mempalace export` markdown snapshots if portable summary is needed). Never sync `work/` via personal cloud or GitHub. |
| **Large palaces (>10k drawers per context)** | Enable MemPalace's built-in `hnsw_max_link_ratio` / `min_free_disk_mb` / `post_mine_integrity_check: scoped` defaults; optionally run `mempalace compress` per wing for AAAK index. |

### Scaling Priorities

1. **First bottleneck — Accidental cross-context pollution via `mempalace` CLI or unconfigured cwd:** Solved up front by eliminating `~/.mempalace/palace` as an active default and interposing `~/.local/bin/mempalace` + `mempalace-ctx`.
2. **Second bottleneck — Multi-machine synchronization without data leakage:** Solved by keeping stores outside `~/projects/` and dotfiles, and enforcing separate backup/sync policies per store (`personal` vs `work`).
3. **Third bottleneck — Legacy OpenCode V1 vs V2 config shape:** `run_onchange_setup-opencode.sh.tmpl` currently writes `config.mcp.<name>` (V1 shape, normalized at runtime to `mcp.servers.<name>`). Migrating the generator to V2 `mcp.servers.<name>` prevents merge surprises when project-level `.opencode/opencode.jsonc` overrides `mcp.servers.mempalace`.

---

## Anti-Patterns

### Anti-Pattern 1: Single Palace with `work-*` and `personal-*` Wings

**What people do:** Keep default `~/.mempalace/palace` and rely on `mempalace.wing` in `.planning/config.json` to separate work and personal projects.
**Why it's wrong:** Wings are logical labels inside one `chroma.sqlite3` database. Any `mempalace search` omitting `--wing`, any `mempalace status`/`wake-up`, or `gsd-mempalace-curator` tunnel discovery scans across all wings, leaking client names/decisions into personal sessions (and vice versa).
**Do this instead:** Physically separate palace directories (`~/.local/share/opencode-memory/work/palace` and `.../personal/palace`) and disable the default global `mempalace` MCP server.

### Anti-Pattern 2: Shell-Wrapper Env Vars as the Primary OpenCode Isolation Mechanism

**What people do:** Export `MEMPALACE_PALACE_PATH` inside `opencode()` in `.zshrc` based on `$PWD` and rely on a single global `mcp.servers.mempalace` entry.
**Why it's wrong:** OpenCode V2 connects TUI/CLI clients to a **shared background service** (`opencode service`). The background daemon inherits the environment of whichever directory started it first, NOT subsequent directories opened in other tabs.
**Do this instead:** Use OpenCode's directory-walk `.opencode/opencode.jsonc` per context root with `"pool": false` and explicit `--palace` / `environment` per server, backed by `mempalace-ctx` re-checking `$PWD` and git remotes at process spawn.

### Anti-Pattern 3: Hardcoding Client Names or Internal Hosts in `dotfiles` Templates

**What people do:** Put actual client/employer directory names (`~/projects/<client>/`) or internal GitLab hostnames directly into `dot_gitconfig.tmpl`, `run_onchange_setup-opencode.sh.tmpl`, or `.planning/` docs committed to public GitHub.
**Why it's wrong:** Leaks employer/client identities and internal infrastructure in public git history (violating `AGENTS.md` §5.1).
**Do this instead:** Prompt for `work_project_dirs` and `work_git_domains` in `.chezmoi.toml.tmpl` (stored only in local `~/.config/chezmoi/chezmoi.toml`) and render `~/.config/opencode/memory-contexts.json` (`0600`) + root `.opencode/opencode.jsonc` files at `chezmoi apply` time.

### Anti-Pattern 4: Global Work Cloud MCPs & Home-Wide Craft Roots

**What people do:** Register work-specific `gcp-cost` (`GOOGLE_CLOUD_PROJECT`) and `aws-pricing` (`AWS_PROFILE`) globally in `~/.config/opencode/opencode.json` (current behavior in `run_onchange_setup-opencode.sh.tmpl` lines 333–367), and pass `--automation-read-root $HOME` to document MCPs.
**Why it's wrong:** Exposes work cloud billing/pricing tools inside personal sessions and allows document MCPs launched in a personal session to read work folders (or vice versa).
**Do this instead:** Move `gcp-cost` / `aws-pricing` into the work `.opencode/opencode.jsonc` profile (or disable them in personal roots), and scope `--automation-read-root` / `--automation-write-root` to the active context's roots where supported.

---

## Integration Points

### External & Existing Local Services

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| **OpenCode V2 Config & MCP** | Global `~/.config/opencode/opencode.json` (`mcp.servers.mempalace.disabled: true`) overridden by per-root `.opencode/opencode.jsonc` (`pool: false`) | Migrate `run_onchange_setup-opencode.sh.tmpl` from V1 `config.mcp.<name>` to V2 `mcp.servers.<name>` so overrides merge cleanly |
| **GSD (`@opengsd/gsd-core` v1.7.0)** | Native `mempalace` capability in `capability-registry.cjs` (`mempalace-recall`, `mempalace-capture`, `gsd-mempalace-curator`) | Per-repo `.planning/config.json` opts into `mempalace.enabled: true` (`memory_mode: "augment"` recommended so `.planning/graphs/` stays intact as offline fallback) |
| **Git (`dot_gitconfig.tmpl`)** | Replace stale `[includeIf "gitdir:~/projects/work/"]` with dynamic `[includeIf "gitdir:..."]` loops over `.work_project_dirs` from `.chezmoi.toml.tmpl` | Fixes existing bug where work repos under `~/projects/<org>/` currently fall back to personal `git_email` |
| **SSH (`private_dot_ssh/config.d/bitbucket.tmpl`)** | Align `bitbucket-work` / `bitbucket-company` SSH host aliases with `work_git_domains` validation in `mempalace-ctx` | Warn if a repo inside a work tree uses a personal SSH alias/remote |
| **Package Managers (`Brewfile`, `Pacfile`, `uv`)** | Install `mempalace` unpinned via `uv tool install mempalace` in `run_onchange_install-packages.sh.tmpl` (and `.ps1.tmpl`) | Honors `PROJECT.md` "always latest" constraint; avoids `pip`/`onnxruntime` system Python conflicts |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| **Chezmoi ↔ Context Routing** | `chezmoi apply` renders `memory-contexts.json` (`0600`) and root `.opencode/opencode.jsonc` files | Work paths never enter git; template uses generic defaults (`~/projects/work`) when `work_project_dirs` is unset |
| **OpenCode ↔ `mempalace-ctx`** | Local stdio MCP (`mempalace-ctx mcp --expect-context <ctx>`) | Re-validates `realpath(cwd)` and `git remote` before launching `mempalace-mcp --palace ...` |
| **GSD Bash Skills ↔ `mempalace` CLI** | `~/.local/bin/mempalace` shim intercepts CLI calls (`wake-up`, `search`, `mine`, `sync`) | Injects `--palace <ctx-palace>` or fails closed (exit 2); GSD `onError: skip` safely continues on unmapped dirs |
| **Work Store ↔ Personal Store** | **None (air-gapped)** | Separate directories (`0700`), separate Chroma/SQLite/KG files, separate `identity.txt`, `cross_project_tunnels` strictly intra-palace |

### v2.0 Cleanup Items (Roadmap Sequencing)

Two small v2.0 carry-over items should be sequenced in the roadmap (either as a quick Phase 0/14 hygiene step before memory implementation, or bundled with the dotfiles template phase):

1. **Narrow `OFFICECLI_SKIP_UPDATE=1` to Linux-only:**
   - **Current state:** Set unconditionally for all OSes in `dot_zshrc.tmpl` (line 740) and `private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl` (line 288), as well as `run_onchange_hydrate_office.sh.tmpl` (line 12).
   - **Target state:** Keep `export OFFICECLI_SKIP_UPDATE=1` in `run_onchange_hydrate_office.sh.tmpl` (prevents mid-provisioning binary self-swap across OSes), wrap `dot_zshrc.tmpl` line 740 in `{{ if eq .chezmoi.os "linux" }}...{{ end }}`, and move `$env:OFFICECLI_SKIP_UPDATE = "1"` from `Microsoft.PowerShell_profile.ps1.tmpl` into `private_dot_config/powershell/profile.linux.ps1.tmpl`.
2. **Reconcile `REQUIREMENTS.md` traceability drift:**
   - **Current state:** As logged in `.planning/v2.0-MILESTONE-AUDIT.md`, `BREW-01` appears in the Traceability table (Phase 5) and `PROJECT.md` Validated list, but is missing its bullet in the checklist of `.planning/REQUIREMENTS.md` (and `.planning/milestones/v2.0/REQUIREMENTS.md` snapshot); additionally, `.planning/REQUIREMENTS.md` still lists all v2.0 requirements under `## Active` rather than archived/validated prior to defining v3.0 `MEM-*` / `ISO-*` requirements.
   - **Target state:** Move v2.0 requirements (including `BREW-01`) into `## Validated` (or reference `.planning/milestones/v2.0/REQUIREMENTS.md`) and populate `## Active` + `## Traceability` cleanly for v3.0.

---

## Sources

- Local repository inspection: `.planning/PROJECT.md`, `.planning/REQUIREMENTS.md`, `.planning/v2.0-MILESTONE-AUDIT.md`, `.chezmoi.toml.tmpl`, `.chezmoiignore`, `dot_gitconfig.tmpl`, `dot_zshrc.tmpl`, `run_onchange_setup-opencode.sh.tmpl`, `private_dot_config/powershell/Microsoft.PowerShell_profile.ps1.tmpl`, `private_dot_config/powershell/profile.linux.ps1.tmpl`, `private_dot_config/private_opencode/AGENTS.md`
- Local runtime inspection: `opencode debug paths`, `opencode debug config`, `~/.config/opencode/opencode.json`, `~/.claude/gsd-core/bin/lib/capability-registry.cjs`, `~/.claude/skills/gsd-mempalace-capture/SKILL.md`, `~/.claude/skills/gsd-mempalace-recall/SKILL.md`, `~/.claude/agents/gsd-mempalace-curator.md`
- OpenCode V2 Official Docs: [Config](https://opencode.ai/docs/config), [MCP Servers](https://opencode.ai/docs/mcp-servers), [Instructions](https://opencode.ai/docs/instructions)
- MemPalace Official Docs: [Configuration](https://mempalaceofficial.com/guide/configuration.html), [CLI Reference](https://mempalaceofficial.com/reference/cli.html)

---
*Architecture research for: Cross-Project Shared Memory (Work / Personal Isolation) — OpenCode, GSD & Chezmoi*
*Researched: 2026-12-14*
