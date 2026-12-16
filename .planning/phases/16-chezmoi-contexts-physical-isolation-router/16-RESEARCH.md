# Phase 16: Chezmoi Contexts, Physical Isolation & Router - Research

**Researched:** 2026-12-16
**Domain:** Chezmoi Go templating, Git `includeIf` conditional routing, fail-closed CLI context resolution (`wiki-ctx`), physical directory isolation, and anti-leak Git ignore/pre-commit guards
**Confidence:** HIGH

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Chezmoi Context Prompts (ISO-01)
- **D-01:** Use separate local path and optional remote URL variables per context in `.chezmoi.toml.tmpl`: `work_wiki_dir`, `work_wiki_url`, `personal_wiki_dir`, `personal_wiki_url` (empty URL supported for local-only personal wikis).
- **D-02:** Use comma-separated strings via `promptStringOnce` (matching existing `ssh_keys` pattern) for `work_project_dirs`, `personal_project_dirs`, `work_git_domains`, and `personal_git_domains`. Empty values disable that context cleanly without errors on single-context machines.
- **D-03:** All templates must read new keys via safe `get . "<key>"` lookups so `chezmoi apply` never fails on machines that have not yet re-run `chezmoi init`.
- **D-04:** Both `work_git_domains` and `personal_git_domains` are prompted optionally and support both bare hostnames (e.g. `gitlab-ssh.example.com`) and `host/org` or `host:org` prefixes (e.g. `bitbucket.org/work-org`, `github.com/personal-user`) so shared Git hosts distinguish `work` vs `personal` accurately.

#### Physical Directory Layout & Git Routing (ISO-02)
- **D-05:** Consolidate local workstation projects under two canonical roots: `~/projects/work/` and `~/projects/personal/` (while keeping `work_project_dirs` / `personal_project_dirs` parameterized in `.chezmoi.toml.tmpl` for colleague portability). During Phase 16 execution, move existing workstation project directories into those two roots (keeping `CloudStorage` symlink targets in place and updating `~/.local/share/chezmoi` symlink to point to the relocated `dotfiles` path).
- **D-06:** `dot_gitconfig.tmpl` must emit `[includeIf "gitdir:..."]` rules for both configured paths and resolved canonical `realpath` targets (handling macOS `CloudStorage` symlinks and paths with spaces cleanly) AND `[includeIf "hasconfig:remote.*.url:..."]` rules for `work_git_domains` (covering `ssh://git@domain:<port>/...`, `git@domain:...`, and `https://...`).
- **D-07:** Support multiple emails/users per context without bloating `chezmoi` prompts: keep `git_email` (global personal default) and `work_email` (`~/.gitconfig-work`), preserve any repo-local `git config --local user.email`, and include an optional unmanaged `[include] path = ~/.gitconfig-local` at the end of `dot_gitconfig.tmpl` so users can add arbitrary extra `includeIf` / identity overrides locally.
- **D-08:** Leave `private_dot_ssh/config.d/bitbucket.tmpl` (`bitbucket-personal`, `bitbucket-sysadmin`, `bitbucket-work`, `bitbucket-company`) untouched.
- **D-09:** Store clean configured root paths in `~/.config/opencode/memory-contexts.json` (mode `0600`) and resolve symlinks (`realpath`) dynamically at runtime inside `wiki-ctx` so newly added symlinks inside `~/projects/work/` work immediately without re-running `chezmoi apply`.

#### Fail-Closed Context Router CLI (ISO-03)
- **D-10:** Implement `~/.local/bin/wiki-ctx` as a fail-closed CLI: exit non-zero on unmapped directories (never fall back to `personal` or `work`) and exit non-zero with a clear error when directory path and `git remote` context conflict.
- **D-11:** Exception for OSS forks in `work`: repos hosted on `github.com` cloned inside `~/projects/work/` resolve cleanly as `work` without false conflict errors unless an explicitly private personal host/org pattern matches; conversely, any `work_git_domains` remote inside `~/projects/personal/` always fails closed.
- **D-12:** `wiki-ctx [path]` defaults to `$PWD` and prints `work` or `personal` (exit `0`), with `--json` (structured metadata including `context`, `wiki_dir`, `wiki_url`, `resolved_path`, `match_source`) and `--wiki-dir` (prints the resolved wiki directory directly). `wiki-ctx` must also recognize `work_wiki_dir` and `personal_wiki_dir` directly even if located outside `project_dirs`.

#### Anti-Leak Ignore & Pre-Commit Guards (ISO-04)
- **D-13:** Protect `dotfiles` via `dotfiles/.gitignore` + a `dotfiles` `pre-commit` hook, and provide an opt-in helper script (`~/.local/bin/git-memory-guard` or equivalent) for individual repos rather than setting a global `core.hooksPath` that could interfere with third-party repo hooks.
- **D-14:** Deploy a lightweight global `~/.config/git/ignore` (`core.excludesfile` in `dot_gitconfig.tmpl`) blocking only universal local memory scratch/index files (`.mempalace*`, Tantivy/SQLite memory caches, `memory-contexts.json`, `opencode-memory-scratch*`) while keeping `.wiki/` and `static/` unblocked globally so dedicated wiki repositories function normally.

### Claude's Discretion
- Exact shell/Python implementation details for `~/.local/bin/wiki-ctx` (consistent with `dot_local/bin/executable_*` patterns and zero impact on `<120ms` Zsh startup).
- Exact `hasconfig:remote.*.url:` glob syntax verification against Git `2.56+` for custom SSH port URLs and `host/org` prefixes.
- Verification test script layout for `wiki-ctx` edge cases (symlinks with spaces, custom SSH ports, conflicts, unmapped paths).

### Deferred Ideas (OUT OF SCOPE)
- Phase 17 (`LOCAL-01`, `LOCAL-02`, `OCMEM-01`, `OCMEM-02`): Local `wiki-sync` hydration, OpenCode V2 `mcp.servers` migration, per-context `.opencode/opencode.jsonc`, and personal wiki runtime wiring (open pending work wiki ADR).
- Phase 18 (`VER-01`, `VER-02`): Automated negative leak audit, `chezmoi apply` idempotency, `<120ms` Zsh check, and docs updates.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| **ISO-01** | Add optional user-local prompts in `.chezmoi.toml.tmpl` (`work_wiki_repo`, `personal_wiki_repo`, `work_project_dirs`, `personal_project_dirs`, `work_git_domains`) without hardcoding client/employer names or private remote URLs in git. | **Reconciled via D-01/D-02/D-04:** Use `work_wiki_dir`, `work_wiki_url`, `personal_wiki_dir`, `personal_wiki_url`, `work_project_dirs`, `personal_project_dirs`, `work_git_domains`, `personal_git_domains` with 4-arg `promptStringOnce . "<key>" "<prompt>" ""` so non-TTY/empty skips yield `""` cleanly. |
| **ISO-02** | Deploy `~/.config/opencode/memory-contexts.json` (`0600`) and fix `dot_gitconfig.tmpl` `includeIf` rules (`gitdir:` canonical `realpath` for macOS `CloudStorage` symlinks and `hasconfig:remote.*.url:` for custom-port SSH Git URLs) so work trees resolve deterministically. | Verified `private_` file prefix (`private_memory-contexts.json.tmpl`) yields `0600`; verified `chezmoi` lacks a `realpath` template function and Git `gitdir:` requires scanning child symlinks + trailing `/`; verified exact Git `2.56.1` `hasconfig:remote.*.url:` wildmatch globs (`*@host:*/**` + `*@host:*`, `ssh://*@host:*/**`). |
| **ISO-03** | Implement a fail-closed context router CLI (`~/.local/bin/wiki-ctx`) that resolves canonical `realpath` and git remotes (including custom-port SSH Git remotes) to `work` or `personal`, and exits non-zero on unmapped or conflicting directories. | Python 3 CLI (`dot_local/bin/executable_wiki-ctx`) using `os.path.realpath`, shallow non-following symlink scan on configured roots, `commonpath` boundary checks, Git remote parsing, and `github.com` work-OSS exception (D-11). Zero impact on Zsh `<120ms` startup. |
| **ISO-04** | Harden `.gitignore` and repo pre-commit / safety guards so cloned wikis, Tantivy/SQLite indexes, `.mempalace*`, and memory scratch files cannot enter `dotfiles` or project repositories (without blocking tracked wiki metadata inside dedicated wiki repos). | `private_dot_config/git/ignore` (`core.excludesfile`), `dotfiles/.gitignore`, `.pre-commit-config.yaml` leak-guard hook + fixing `chezmoi-template-check` for `.chezmoi.toml.tmpl`, `.git/hooks/pre-commit` activation, and `dot_local/bin/executable_git-memory-guard` opt-in repo hook helper. |
</phase_requirements>

## Project Constraints (from AGENTS.md)

- **Zero private data in tracked files or `.planning/`** [VERIFIED: `AGENTS.md`]: Never hardcode usernames, logins, passwords, client/employer names, internal hostnames, or private URLs. Keep all examples generic (e.g., `git.example.com`, `bitbucket.org/work-org`, `github.com/personal-user`).
- **Chezmoi template conventions** [VERIFIED: `AGENTS.md`]: Use Go template `{{ if eq .chezmoi.os "..." }}` instead of runtime `$OSTYPE`; test templates with `chezmoi execute-template`; preview with `chezmoi diff` before `chezmoi apply`.
- **Zsh performance budget (`<120ms`)** [VERIFIED: `AGENTS.md`, `dot_zshrc.tmpl`]: Do not source `wiki-ctx` or heavy checks in `dot_zshrc.tmpl`. Current budget ~96ms measured via `hyperfine -N --warmup 3 zsh -i -c exit`.
- **Python style** [VERIFIED: global `AGENTS.md`]: Type annotations on functions, small focused functions, explicit error handling.
- **Git commits** [VERIFIED: `AGENTS.md`]: Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`), lowercase descriptions, no trailing period.

## Summary

Phase 16 establishes the local physical boundary and deterministic routing layer before Phase 17 wires `wiki-sync` and OpenCode V2 configs. Empirical testing against the workstation's installed toolchain (`chezmoi v2.75.0`, `git 2.56.1`, `Python 3.15.3`, `pre-commit 4.7.0`) uncovered four critical implementation constraints that would otherwise break templates or fail silently at runtime:

1. **Chezmoi lacks a `realpath` template function and `promptStringOnce` behaves unexpectedly without a 4th arg in non-TTY mode:** Testing `chezmoi execute-template` showed `function "realpath" not defined` (`RC=1`), and 3-arg `promptStringOnce` returns the literal prompt text when `--stdinisatty=false` (breaking non-interactive CI/Phase 18 onboarding simulations). Passing `""` as the 4th arg returns empty string cleanly, and POSIX symlink resolution in `dot_gitconfig.tmpl` must use `output "sh" "-c" ...` (guarded with `ne .chezmoi.os "windows"`).
2. **Git `gitdir:` resolves symlinks to their real target, and `hasconfig:remote.*.url:` has strict wildmatch rules for `:` vs `/`:** Empirical Git `2.56.1` tests proved that: (a) a repo inside `~/projects/work/tasks` (where `tasks` is a symlink into `CloudStorage`) does **not** match `[includeIf "gitdir:~/projects/work/"]` — `dot_gitconfig.tmpl` must scan child symlinks inside `work_project_dirs` and emit `[includeIf "gitdir:<resolved_realpath>/"]` with a mandatory trailing `/`; (b) `[includeIf "hasconfig:remote.*.url:*@host:**"]` **fails** to match SCP-style URLs like `git@host:org/repo.git` because `**` requires a `/` boundary — patterns must emit both `*@host:*/**` and `*@host:*`; and (c) `[url "git@bitbucket.org:"] insteadOf` does **not** rewrite URLs before `hasconfig:remote.*.url:` evaluation, so raw `https://` patterns are required too.
3. **`private_` file prefix & `.pre-commit-config.yaml` gaps:** In `private_dot_config/private_opencode/`, files without a `private_` filename prefix deploy as `0644` (`AGENTS.md` is `0644`), so `memory-contexts.json` must be named `private_memory-contexts.json.tmpl` to enforce `0600`. Also, `.git/hooks/pre-commit` is not yet installed in `dotfiles`, and `.pre-commit-config.yaml`'s `chezmoi-template-check` currently fails on `.chezmoi.toml.tmpl` because it omits `--init --stdinisatty=false`.

**Primary recommendation:** Implement `dot_local/bin/executable_wiki-ctx` in Python 3 (stdlib only: `json`, `os`, `pathlib`, `subprocess`, `sys`, `urllib.parse`), resolve child symlinks dynamically at runtime via shallow non-following `os.scandir`, use explicit 4-arg `promptStringOnce` in `.chezmoi.toml.tmpl`, and verify every Git `includeIf` glob pattern with an automated sandbox test suite under `$TMPDIR`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Context parameter storage (`work_*`, `personal_*`) | Chezmoi local config (`~/.config/chezmoi/chezmoi.toml`) | `.chezmoi.toml.tmpl` | Keeps private client/org paths & URLs out of public git while remaining portable to colleagues (D-01..D-04) |
| Runtime context contract (`memory-contexts.json`, `0600`) | Chezmoi template (`private_dot_config/private_opencode/private_memory-contexts.json.tmpl`) | `wiki-ctx` / Phase 17 `wiki-sync` | Single source of truth for Phase 16 `wiki-ctx` and Phase 17 `wiki-sync` / OpenCode wiring (D-09) |
| Git identity routing | `dot_gitconfig.tmpl` + `~/.gitconfig-work` + unmanaged `~/.gitconfig-local` | `git config --local` | Git-native `gitdir:` + `hasconfig:remote.*.url:` selects `work_email` automatically without per-repo manual steps (D-06, D-07) |
| Fail-closed context routing CLI | `dot_local/bin/executable_wiki-ctx` | Downstream callers (`wiki-sync`, OpenCode) | Enforces canonical `realpath` + remote conflict checks and exits non-zero on unmapped/conflicting dirs (D-10..D-12) |
| Anti-leak ignore & commit guards | `private_dot_config/git/ignore`, `.gitignore`, `.pre-commit-config.yaml` | `dot_local/bin/executable_git-memory-guard` | Protects `dotfiles` + global scratch files without breaking dedicated wiki repos or overriding third-party `core.hooksPath` (D-13, D-14) |

## Standard Stack

No external packages (npm, PyPI, or crates) are added in Phase 16. All deliverables rely on tools already installed on macOS (`Brewfile`) and Arch Linux (`Pacfile`) plus Python 3 standard library.

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| `chezmoi` | `v2.75.0` [VERIFIED: `chezmoi --version`] | Template rendering, `0600` file deployment, `promptStringOnce` local config | Existing repo dotfile manager |
| `git` | `2.56.1` [VERIFIED: `git --version`] | Conditional includes (`gitdir:`, `hasconfig:remote.*.url:`), `core.excludesfile`, hooks | Supports `hasconfig:remote.*.url:` (added in Git 2.36+) |
| `python3` | `3.15.3` (mise) / system [VERIFIED: `python3 --version`] | `wiki-ctx` CLI implementation (stdlib only) | Present on macOS and Arch (`Pacfile`); avoids brittle bash JSON/URL/realpath escaping |
| `pre-commit` | `4.7.0` [VERIFIED: `pre-commit --version`] | `dotfiles` repo pre-commit checks | Already configured in `.pre-commit-config.yaml` and listed in `Brewfile`/`Pacfile` |

### Supporting
| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| `bash` (`set -euo pipefail`) | system | `git-memory-guard` helper and `pre-commit` leak-guard script | Matches `dot_local/bin/executable_*` shell helper style |
| `readlink -f` / `find` | POSIX/macOS/coreutils [VERIFIED: macOS `readlink -f` & `/bin/realpath`] | Resolving symlinked project subdirectories inside `dot_gitconfig.tmpl` | Guarded under `ne .chezmoi.os "windows"` |

**Package Legitimacy Gate:** Skipped — zero third-party packages installed.

## Architecture Patterns

### System Architecture Diagram

```
  ~/.config/chezmoi/chezmoi.toml (local-only private paths/domains/URLs)
                 │
                 ▼  chezmoi apply
     ┌───────────┼───────────────────────────────┐
     │           │                               │
     ▼           ▼                               ▼
~/.gitconfig   ~/.config/opencode/           ~/.config/git/ignore
(includeIf:     memory-contexts.json (0600)   (core.excludesfile)
 gitdir +        │
 hasconfig +     ▼
 ~/.gitconfig-  ~/.local/bin/wiki-ctx [path] [--json | --wiki-dir]
 local)          ├─► 1. Canonicalize target via realpath
                 ├─► 2. Resolve configured roots + shallow child symlinks
                 ├─► 3. Match work/personal path (or fail closed: unmapped)
                 ├─► 4. Inspect `git remote` URLs (work domains, personal domains,
                 │      github.com OSS exception in work)
                 └─► 5. Emit context/JSON (exit 0) OR fail closed (exit non-zero)
```

### Recommended Project Structure
```
dotfiles/
├── .chezmoi.toml.tmpl                                   # ISO-01: 8 optional context prompts
├── .gitignore                                           # ISO-04: block memory/wiki artifacts in dotfiles
├── .pre-commit-config.yaml                              # ISO-04: fix chezmoi-template-check + leak guard
├── dot_gitconfig.tmpl                                   # ISO-02/04: excludesfile, dynamic includeIf, ~/.gitconfig-local
├── dot_local/bin/
│   ├── executable_wiki-ctx                              # ISO-03: Python 3 fail-closed router CLI
│   └── executable_git-memory-guard                      # ISO-04: opt-in repo pre-commit guard helper
├── private_dot_config/
│   ├── git/ignore                                       # ISO-04: global core.excludesfile
│   └── private_opencode/
│       └── private_memory-contexts.json.tmpl            # ISO-02: 0600 context contract JSON
└── scripts/
    └── pre-commit-leak-guard.sh                         # ISO-04: dotfiles pre-commit anti-leak check (ignored from ~ via .chezmoiignore!)
```
*Note:* If `scripts/pre-commit-leak-guard.sh` is added in the repo root, add `scripts/` (or `scripts/pre-commit-leak-guard.sh`) to `.chezmoiignore` so `chezmoi apply` never deploys `~/scripts/` into `$HOME`! Also add `tests/` to `.chezmoiignore` in preparation for Phase 18 (`18-CONTEXT.md` D-01).

### Pattern 1: Safe `chezmoi` Access + `hasKey` Fallback (D-03)
**What:** Read all new `.chezmoi.toml.tmpl` keys via `get . "<key>" | default ""`. For `work_project_dirs`, distinguish between "key absent (user hasn't re-run `chezmoi init` yet)" and "key explicitly set to `""` (work context disabled)".
**When to use:** `.chezmoi.toml.tmpl`, `dot_gitconfig.tmpl`, and `private_memory-contexts.json.tmpl`.
**Example:**
```gotemplate
{{- /* Fallback to ~/projects/work ONLY if work_email is set AND work_project_dirs was never initialized */ -}}
{{- $rawWorkDirs := "" -}}
{{- if hasKey . "work_project_dirs" -}}
{{-   $rawWorkDirs = get . "work_project_dirs" | default "" -}}
{{- else if get . "work_email" -}}
{{-   $rawWorkDirs = "~/projects/work" -}}
{{- end -}}
```
[VERIFIED: `chezmoi execute-template` confirms `get . "missing" | default ""` returns `""` cleanly without error]

### Pattern 2: `memory-contexts.json` Contract Schema (`0600`)
**What:** Clean JSON schema storing expanded configured root paths (`~` expanded to `.chezmoi.homeDir`), wiki dir/URL, git domains, and enabled booleans. Designed to serve both Phase 16 (`wiki-ctx`) and Phase 17 (`wiki-sync`, OpenCode context wiring) without schema churn.
**Example:**
```json
{
  "version": 1,
  "contexts": {
    "work": {
      "enabled": true,
      "project_dirs": ["/Users/example/projects/work"],
      "wiki_dir": "/Users/example/projects/work/wiki",
      "wiki_url": "ssh://git@git.example.com:2222/team/wiki.git",
      "git_domains": ["git.example.com", "bitbucket.org/work-org"]
    },
    "personal": {
      "enabled": true,
      "project_dirs": ["/Users/example/projects/personal"],
      "wiki_dir": "/Users/example/projects/personal/wiki",
      "wiki_url": "",
      "git_domains": ["github.com/personal-user", "bitbucket.org/personal-org"]
    }
  }
}
```
Note: `enabled` for a context is `true` iff any of `project_dirs`, `wiki_dir`, or `git_domains` is non-empty. Symlinks inside `project_dirs` are NOT pre-expanded into `memory-contexts.json` — per D-09, `wiki-ctx` resolves them dynamically at runtime.

### Pattern 3: `wiki-ctx` Resolution & Conflict Rules (D-09..D-12)
**What:** Deterministic path-first resolution with runtime symlink indexing and git-remote cross-verification.
**Algorithm:**
1. **Load config:** Read `$WIKI_CTX_CONFIG` (default `~/.config/opencode/memory-contexts.json`). Fail closed (exit 2) if missing or invalid JSON.
2. **Canonicalize target:** `resolved_target = os.path.realpath(arg_path or os.getcwd())`. Also inspect `abspath(arg_path or os.getcwd())` for diagnostic clarity, but match on canonical paths.
3. **Build path index per enabled context:**
   - For each `wiki_dir`: add `(realpath(wiki_dir), "wiki_dir")`.
   - For each `proj_dir`: add `(realpath(proj_dir), "project_dir")`, AND if `proj_dir` is an existing directory, perform a non-following `os.scandir` up to depth 2 to collect `(realpath(entry.path), "symlink_project_dir")` for any symlink inside `proj_dir` (never descending into symlinked directories such as CloudStorage).
4. **Path match (longest/most-specific or overlap check):**
   - Use `Path(resolved_target).is_relative_to(Path(root))` (never naive string prefix).
   - Check matches against both `work` and `personal`.
   - If **both** `work` and `personal` match → **fail closed** (exit 1: ambiguous overlapping configuration).
   - If **neither** matches → **fail closed** (exit 1: unmapped directory, never fall back to `personal` or `work`).
   - Otherwise `path_ctx` is `"work"` or `"personal"`, with `match_source` prioritizing `"wiki_dir"` > `"project_dir"` > `"symlink_project_dir"`.
5. **Extract & verify Git remotes:**
   - Determine git check dir: `resolved_target` if it is a directory, else `os.path.dirname(resolved_target)` (supports passing a file path inside a repo!).
   - Run `git -C <dir> config --get-regexp '^remote\..*\.url$'` (non-fatal if not a git repo or no remotes configured).
   - Parse every remote URL into `(host, path_without_leading_slash_or_dot_git)`:
     - `ssh://[user@]host[:port]/path` → `urllib.parse.urlsplit`
     - `https://[user@]host[:port]/path`, `http://...`, `git://...` → `urllib.parse.urlsplit`
     - SCP-like `[user@]host:path` (no `://`, has `:` before first `/`) → split on `@` and `:`
   - Match parsed remotes against `work.git_domains` and `personal.git_domains`:
     - Normalize domain rule `:` → `/`:
       - If rule has `/`: `(rule_host, rule_org)` matches iff `host == rule_host` and `(path == rule_org or path.startswith(rule_org + "/"))`.
       - If rule is bare `rule_host`: matches iff `host == rule_host`.
   - **Enforce D-10 + D-11 conflict rules:**
     - If `path_ctx == "personal"`: ANY remote matching `work.git_domains` → **fail closed** (exit 1: conflict — work remote inside personal directory).
     - If `path_ctx == "work"`:
       - If a remote matches an **explicit `host/org` (or `host:org`) rule** in `personal.git_domains` → **fail closed** (exit 1).
       - If a remote matches a **non-`github.com` bare host** in `personal.git_domains` → **fail closed** (exit 1).
       - If a remote is on `github.com` and does NOT match any explicit `github.com/<personal-org>` rule → **allowed as OSS fork** (D-11), resolves cleanly as `work`!
6. **Output:**
   - `--wiki-dir`: print `wiki_dir` for `path_ctx`; if empty, **fail closed** (exit 1: no `wiki_dir` configured).
   - `--json`: print JSON `{ "context", "wiki_dir", "wiki_url", "resolved_path", "match_source" }`.
   - Default: print `work` or `personal`, exit `0`.

### Anti-Patterns to Avoid
- **Global `core.hooksPath`:** Breaks third-party repos that rely on Husky, Lefthook, or local `pre-commit` hooks (explicitly banned by D-13).
- **Blocking `.wiki/` or `static/` in `~/.config/git/ignore`:** Breaks commits inside dedicated wiki repositories (D-14). Block `.wiki/` only in `dotfiles/.gitignore` and non-wiki project hooks (`git-memory-guard`).
- **String prefix matching for paths:** `/Users/me/projects/work` falsely matches `/Users/me/projects/work-personal`. Always use `Path.is_relative_to` or `os.path.commonpath` (and trailing `/` in Git `gitdir:`).
- **Using `chezmoi`'s `realpath` or `hasKey` on `splitn`:** `realpath` does not exist in `chezmoi v2.75.0`, and `hasKey` fails on Sprig's `map[string]string` from `splitn`. Use `output "sh"` + `splitList "/"`.
- **Running `wiki-ctx` inside `dot_zshrc.tmpl`:** Unnecessary for Phase 16 and risks degrading the `<120ms` Zsh startup budget.

## Runtime State Inventory

Because D-05 consolidates `~/projects/*` into `~/projects/work/` and `~/projects/personal/`, runtime/filesystem state outside git must be updated during Phase 16 execution:

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| **Stored data** | `~/projects/` currently contains flat directories: 3 client/work dirs + `academy` + `tasks` symlink (target in `~/Library/CloudStorage/...`); plus personal dirs `software` (containing `dotfiles`, `365-bridge`, etc.), `fro`, `python-drawings`, `3d print`, `.idea` [VERIFIED: `ls -la ~/projects/`] | Move work dirs & `tasks` symlink (preserving symlink target!) into `~/projects/work/`; move `software`, `fro`, `python-drawings`, `3d print` into `~/projects/personal/`. Keep `CloudStorage` target untouched. |
| **Live service config** | `~/.config/chezmoi/chezmoi.toml` currently has 13 keys and lacks the 8 new `work_*` / `personal_*` keys [VERIFIED: Python `tomllib` inspection]; `dot_zshrc.tmpl` has `alias projects='cd ~/projects'` (still valid); `~/Library/LaunchAgents/`, `~/.config/opencode/opencode.json`, `~/.ssh/` have zero hardcoded `projects/` refs [VERIFIED: `grep`]. | Run `chezmoi init` (or update `~/.config/chezmoi/chezmoi.toml` data) to populate the 8 new local context keys after updating `.chezmoi.toml.tmpl`. |
| **OS-registered state** | `~/.local/share/chezmoi` is a symlink pointing to `~/projects/software/dotfiles` [VERIFIED: `ls -la ~/.local/share/chezmoi`]. OpenCode session `cwd` will be invalidated when `dotfiles` moves. | Update symlink: `ln -sfn ~/projects/personal/software/dotfiles ~/.local/share/chezmoi`. Run `dotfiles` relocation at the end of execution (or `session.move` if executing via OpenCode). |
| **Secrets/env vars** | None — all secrets live in Keychain/Secret Service via `get-secret`; `chezmoi.toml` holds non-secret context config only [VERIFIED: `.chezmoi.toml.tmpl`, `get-secret`]. | None |
| **Build artifacts / Git hooks** | `.git/hooks/pre-commit` is NOT installed in `dotfiles` (only `.sample` hooks exist) [VERIFIED: `ls -la .git/hooks/`]. | Run `pre-commit install` in `dotfiles` after updating `.pre-commit-config.yaml`. |

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| File permissions `0600` on `memory-contexts.json` | `chmod` inside a `run_onchange_` script | Chezmoi `private_` prefix (`private_memory-contexts.json.tmpl`) | Chezmoi enforces `0600` atomically on every `chezmoi apply` |
| Git hook orchestration in `dotfiles` | Custom `.git/hooks/pre-commit` bypassing `.pre-commit-config.yaml` | `pre-commit` (`4.7.0`, already configured in `.pre-commit-config.yaml`) + local hook entry | Preserves existing `trailing-whitespace`, `shellcheck`, and `chezmoi-template-check` hooks |
| Path containment / URL parsing in Bash | Regex/prefix string matching in pure Bash | Python 3 `pathlib.Path.is_relative_to`, `os.path.realpath`, `urllib.parse.urlsplit` | Correctly handles spaces, symlinks, relative `..`, SCP URLs, custom SSH ports, and valid `--json` escaping |
| Multiple work/personal Git emails via chezmoi prompts | Extra `chezmoi` array prompts per repo/client | `[include] path = ~/.gitconfig-local` at end of `dot_gitconfig.tmpl` + `git config --local` (D-07) | Keeps onboarding simple while allowing arbitrary local `includeIf` overrides |

## Common Pitfalls

### Pitfall 1: `chezmoi` Has No `realpath` Template Function, and Git `gitdir:` Follows Symlinks
**What goes wrong:** Using `{{ realpath ... }}` in a `.tmpl` file throws `function "realpath" not defined` (`chezmoi v2.75.0`). Meanwhile, using only `[includeIf "gitdir:~/projects/work/"]` in `dot_gitconfig.tmpl` fails for repos inside `~/projects/work/tasks` because Git resolves symlinks internally to `~/Library/CloudStorage/...` before matching `gitdir:`.
**Why it happens:** Verified empirically in `chezmoi v2.75.0` and `git 2.56.1`. Even `git -C ~/projects/work/tasks/repo config user.email` resolves `--git-dir` through the `tasks` symlink to `CloudStorage`.
**How to avoid:** In `dot_gitconfig.tmpl` (when `ne .chezmoi.os "windows"`), run `output "sh" "-c"` passing each configured dir as `$1` (`--`) to resolve `readlink -f "$p"` AND `find "$p" -maxdepth 2 -type l -exec readlink -f {} +`, deduplicate with `uniq`, and emit `[includeIf "gitdir:<dir>/"]` (with mandatory trailing `/`) for both configured and resolved paths.
**Warning signs:** `git config user.email` inside a symlinked `CloudStorage` repo returns `personal` email instead of `work_email`.

### Pitfall 2: Git `hasconfig:remote.*.url:` Fails on `*@host:**` for SCP URLs
**What goes wrong:** Writing `[includeIf "hasconfig:remote.*.url:*@git.example.com:**"]` does **not** match `git@git.example.com:team/app.git`.
**Why it happens:** Verified empirically in `git 2.56.1`: Git's wildmatch treats `**` after `:` (without a `/` boundary) literally, so `*@git.example.com:**` and `*@git.example.com:*` both fail on `git@git.example.com:team/app.git`. Meanwhile `*@git.example.com:*/**` matches `team/app.git` and `team/sub/app.git`, while `*@git.example.com:*` matches root-level `repo.git`.
**How to avoid:** For bare host `H`, emit BOTH `*@H:*/**` and `*@H:*`, plus `ssh://*@H:*/**`, `ssh://*@H/**`, `ssh://H:*/**`, `ssh://H/**`, `https://H/**`, and `https://*@H/**`. For `host/org` (`H/O`), emit `ssh://*@H:*/O/**`, `ssh://*@H/O/**`, `ssh://H:*/O/**`, `ssh://H/O/**`, `*@H:O/**`, `https://H/O/**`, and `https://*@H/O/**`.
**Warning signs:** Custom-port `ssh://` works, but `git@host:org/repo.git` falls back to personal `git_email`.

### Pitfall 3: `promptStringOnce` 3-Arg Form Returns Prompt Text in Non-TTY Mode
**What goes wrong:** `promptStringOnce . "work_wiki_dir" "Work wiki dir (leave empty to skip)"` returns `"Work wiki dir (leave empty to skip)"` instead of `""` when `--stdinisatty=false` (e.g., Phase 18 fresh-colleague sandbox tests).
**Why it happens:** Verified empirically with `chezmoi execute-template --init --stdinisatty=false`.
**How to avoid:** Always pass `""` as the 4th argument: `promptStringOnce . "work_wiki_dir" "Work wiki dir (leave empty to skip)" ""`.

### Pitfall 4: `.pre-commit-config.yaml` Fails on `.chezmoi.toml.tmpl`
**What goes wrong:** Existing `chezmoi-template-check` runs `chezmoi execute-template < "$f"` on all `*.tmpl` files, which fails (`exit 1`) on `.chezmoi.toml.tmpl` because `promptStringOnce` requires `--init`.
**Why it happens:** Verified empirically; `.git/hooks/pre-commit` was not previously installed, hiding this bug.
**How to avoid:** Update `chezmoi-template-check` in `.pre-commit-config.yaml` to pass `--init --stdinisatty=false` when checking `.chezmoi.toml.tmpl`, and run `pre-commit install`.

### Pitfall 5: `insteadOf` Does Not Rewrite URLs Before `hasconfig:remote.*.url:`
**What goes wrong:** `dot_gitconfig.tmpl` has `[url "git@bitbucket.org:"] insteadOf = https://bitbucket.org/`. Relying only on `git@bitbucket.org:...` in `hasconfig` misses repos whose `.git/config` stores `https://bitbucket.org/work-org/repo.git`.
**Why it happens:** Verified empirically in `git 2.56.1` — `hasconfig:remote.*.url:` inspects the raw configured remote URL before `insteadOf`.
**How to avoid:** Include both SSH (`*@H:O/**`, `ssh://...`) and `https://H/O/**` patterns in `hasconfig:remote.*.url:`.

### Pitfall 6: Moving `~/projects/software/dotfiles` Mid-Execution Breaks Relative/Cached Paths
**What goes wrong:** Relocating `dotfiles` from `~/projects/software/dotfiles` to `~/projects/personal/software/dotfiles` while `chezmoi` or the active shell/agent still points to the old path.
**How to avoid:** Perform the directory consolidation + `ln -sfn ~/projects/personal/software/dotfiles ~/.local/share/chezmoi` as an explicit ordered step, verify `chezmoi source-path` resolves to the new location, and update any active OpenCode session cwd (`session.move`) if needed.

## Code Examples

### 1. Verified `dot_gitconfig.tmpl` Work `includeIf` & Local Override Block
```gotemplate
[core]
	editor = vim
	excludesfile = ~/.config/git/ignore
...
{{ if get . "work_email" -}}
{{- $home := .chezmoi.homeDir -}}
{{- $rawDirs := list -}}
{{- $projDirsStr := "" -}}
{{- if hasKey . "work_project_dirs" -}}
{{-   $projDirsStr = get . "work_project_dirs" | default "" -}}
{{- else -}}
{{-   $projDirsStr = "~/projects/work" -}}
{{- end -}}
{{- range (splitList "," $projDirsStr) -}}
{{-   $d := trim . -}}
{{-   if $d -}}
{{-     if eq $d "~" -}}{{ $d = $home }}{{- else if hasPrefix "~/" $d -}}{{ $d = printf "%s/%s" $home (trimPrefix "~/" $d) }}{{- end -}}
{{-     $rawDirs = append $rawDirs $d -}}
{{-   end -}}
{{- end -}}
{{- $wikiDir := get . "work_wiki_dir" | default "" | trim -}}
{{- if $wikiDir -}}
{{-   if eq $wikiDir "~" -}}{{ $wikiDir = $home }}{{- else if hasPrefix "~/" $wikiDir -}}{{ $wikiDir = printf "%s/%s" $home (trimPrefix "~/" $wikiDir) }}{{- end -}}
{{-   $rawDirs = append $rawDirs $wikiDir -}}
{{- end -}}
{{- $gitDirs := list -}}
{{- range $d := $rawDirs -}}
{{-   $d = trimSuffix "/" $d -}}
{{-   $gitDirs = append $gitDirs $d -}}
{{-   if ne $.chezmoi.os "windows" -}}
{{-     $resolved := output "sh" "-c" "p=\"$1\"; [ -e \"$p\" ] && readlink -f \"$p\" || true; [ -d \"$p\" ] && find \"$p\" -maxdepth 2 -type l -exec readlink -f {} + 2>/dev/null || true" "--" $d | trim -}}
{{-     range (splitList "\n" $resolved) -}}
{{-       $r := trimSuffix "/" (trim .) -}}
{{-       if $r -}}{{ $gitDirs = append $gitDirs $r }}{{- end -}}
{{-     end -}}
{{-   end -}}
{{- end -}}
{{- range ($gitDirs | uniq) }}
[includeIf "gitdir:{{ . }}/"]
	path = ~/.gitconfig-work
{{- end }}
{{- range (splitList "," (get . "work_git_domains" | default "")) -}}
{{-   $dom := trim . -}}
{{-   if $dom -}}
{{-     $norm := trimSuffix "/" (replace ":" "/" $dom) -}}
{{-     $parts := splitList "/" $norm -}}
{{-     if gt (len $parts) 1 -}}
{{-       $host := index $parts 0 -}}
{{-       $org := join "/" (slice $parts 1) }}
[includeIf "hasconfig:remote.*.url:ssh://*@{{ $host }}:*/{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://*@{{ $host }}/{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://{{ $host }}:*/{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://{{ $host }}/{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:*@{{ $host }}:{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:https://{{ $host }}/{{ $org }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:https://*@{{ $host }}/{{ $org }}/**"]
	path = ~/.gitconfig-work
{{-     else }}
[includeIf "hasconfig:remote.*.url:ssh://*@{{ $norm }}:*/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://*@{{ $norm }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://{{ $norm }}:*/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:ssh://{{ $norm }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:*@{{ $norm }}:*/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:*@{{ $norm }}:*"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:https://{{ $norm }}/**"]
	path = ~/.gitconfig-work
[includeIf "hasconfig:remote.*.url:https://*@{{ $norm }}/**"]
	path = ~/.gitconfig-work
{{-     end -}}
{{-   end -}}
{{- end }}
{{ end }}
# Optional unmanaged local overrides (extra includeIf rules, client-specific emails)
[include]
	path = ~/.gitconfig-local
```
[VERIFIED: Tested empirically with `chezmoi execute-template` v2.75.0 and `git` 2.56.1]

### 2. Verified `private_dot_config/git/ignore` (D-14)
```gitignore
# Universal local AI memory scratch & index artifacts
# Keep .wiki/ and static/ unblocked globally so dedicated wiki repos work normally
.mempalace
.mempalace/
.mempalace*
memory-contexts.json
opencode-memory/
opencode-memory-scratch*
.tantivy/
*.tantivy/
tantivy-index/
*memory*.sqlite*
*memory*.db*
.wiki-cache/
.llm-wiki-cache/
```

## Assumptions Log

All technical behaviors (`chezmoi v2.75.0` template functions, `promptStringOnce` non-TTY defaults, `git 2.56.1` `gitdir:` symlink resolution, `hasconfig:remote.*.url:` wildmatch rules, `pre-commit 4.7.0`, and workstation `~/projects/` layout) were verified empirically in this session. Zero `[ASSUMED]` claims remain.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| `chezmoi` | Template rendering & apply (`ISO-01`, `ISO-02`) | ✓ | `v2.75.0` | — |
| `git` | Conditional includes & hooks (`ISO-02`, `ISO-04`) | ✓ | `2.56.1` | — |
| `python3` | `wiki-ctx` CLI (`ISO-03`) | ✓ | `3.15.3` | `/usr/bin/python3` |
| `pre-commit` | `dotfiles` pre-commit checks (`ISO-04`) | ✓ | `4.7.0` | Direct `.git/hooks/pre-commit` script |
| `readlink` / `find` | Symlink resolution in `dot_gitconfig.tmpl` | ✓ | macOS/POSIX | Python `os.path.realpath` |

**Missing dependencies with no fallback:** None.

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | N/A (local workstation filesystem/Git routing; SSH keys untouched per D-08) |
| V3 Session Management | No | N/A |
| V4 Access Control | Yes | Fail-closed `wiki-ctx` (exit non-zero on unmapped/conflicting paths), `0600` on `memory-contexts.json` via `private_` prefix |
| V5 Input Validation | Yes | `os.path.realpath` canonicalization, `Path.is_relative_to` boundary check (no string-prefix bypass), positional `$1` arg passing in `dot_gitconfig.tmpl` `sh -c` |
| V6 Cryptography | No | N/A |

### Known Threat Patterns for Local Isolation & Dotfiles Hygiene

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Private client/employer names or URLs committed to public `dotfiles` | Information Disclosure | Store private context data strictly in `~/.config/chezmoi/chezmoi.toml` + `0600` `memory-contexts.json`; block via `dotfiles/.gitignore` and `.pre-commit-config.yaml` leak-guard hook reading local `chezmoi.toml` at commit time |
| Symlink traversal / unmapped directory falling back to wrong context | Elevation of Privilege / Spoofing | Canonicalize paths via `os.path.realpath`; resolve shallow symlinks inside `project_dirs` dynamically; fail closed (`exit 1`) on unmapped or conflicting directories (`wiki-ctx`) |
| Shell injection via directory names containing spaces or `$` in `dot_gitconfig.tmpl` | Tampering | Pass paths as positional `$1` (`--` separator) to `sh -c` instead of string interpolation |
| Accidental commit of `.mempalace*`, Tantivy/SQLite indexes, or `memory-contexts.json` | Information Disclosure | Global `~/.config/git/ignore`, `dotfiles/.gitignore`, `pre-commit`, and opt-in `git-memory-guard` |

## Sources

### Primary (HIGH confidence)
- Local repository files read: `.chezmoi.toml.tmpl`, `dot_gitconfig.tmpl`, `dot_gitconfig-work.tmpl`, `private_dot_ssh/config.d/bitbucket.tmpl`, `.gitignore`, `.chezmoiignore`, `.pre-commit-config.yaml`, `dot_local/bin/executable_get-secret`, `dot_local/bin/executable_sync-brewfile`, `dot_local/bin/executable_litellm-patch`, `dot_zshrc.tmpl`, `Brewfile`, `Pacfile`, `AGENTS.md`, `16-CONTEXT.md`, `17-CONTEXT.md`, `18-CONTEXT.md`.
- Empirical CLI verification against installed binaries: `chezmoi v2.75.0` (`execute-template` with `--init`, `--stdinisatty=false`, `--override-data`), `git 2.56.1` (temp sandbox tests for `gitdir:` symlinks/spaces/trailing slash and `hasconfig:remote.*.url:` SCP/SSH-port/HTTPS/`insteadOf`), `Python 3.15.3`, `pre-commit 4.7.0`.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — verified installed versions and existing codebase patterns
- Architecture: HIGH — empirically verified `chezmoi` template syntax, `0600` prefix rules, and Git `2.56.1` `includeIf` behavior
- Pitfalls: HIGH — 6 concrete edge cases discovered and verified via reproduction in `$TMPDIR`

**Research date:** 2026-12-16
**Valid until:** 2027-01-15 (30 days; stable local CLI/Git tooling)
