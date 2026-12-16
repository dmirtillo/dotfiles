# Phase 16: Chezmoi Contexts, Physical Isolation & Router - Context

**Gathered:** 2026-12-16
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 16 configures the `chezmoi`-portable local environment for physical `work` / `personal` isolation (`ISO-01`..`ISO-04`): optional user-local context prompts in `.chezmoi.toml.tmpl`, `~/.config/opencode/memory-contexts.json` (`0600`), deterministic `dot_gitconfig.tmpl` `includeIf` routing (with multi-email local override support and existing SSH profile preservation), fail-closed `~/.local/bin/wiki-ctx` context resolution, physical directory consolidation under `~/projects/work/` and `~/projects/personal/`, and `.gitignore` / pre-commit leak guards.

</domain>

<decisions>
## Implementation Decisions

### Chezmoi Context Prompts (ISO-01)
- **D-01:** Use separate local path and optional remote URL variables per context in `.chezmoi.toml.tmpl`: `work_wiki_dir`, `work_wiki_url`, `personal_wiki_dir`, `personal_wiki_url` (empty URL supported for local-only personal wikis).
- **D-02:** Use comma-separated strings via `promptStringOnce` (matching existing `ssh_keys` pattern) for `work_project_dirs`, `personal_project_dirs`, `work_git_domains`, and `personal_git_domains`. Empty values disable that context cleanly without errors on single-context machines.
- **D-03:** All templates must read new keys via safe `get . "<key>"` lookups so `chezmoi apply` never fails on machines that have not yet re-run `chezmoi init`.
- **D-04:** Both `work_git_domains` and `personal_git_domains` are prompted optionally and support both bare hostnames (e.g. `gitlab-ssh.example.com`) and `host/org` or `host:org` prefixes (e.g. `bitbucket.org/work-org`, `github.com/personal-user`) so shared Git hosts distinguish `work` vs `personal` accurately.

### Physical Directory Layout & Git Routing (ISO-02)
- **D-05:** Consolidate local workstation projects under two canonical roots: `~/projects/work/` and `~/projects/personal/` (while keeping `work_project_dirs` / `personal_project_dirs` parameterized in `.chezmoi.toml.tmpl` for colleague portability). During Phase 16 execution, move existing workstation project directories into those two roots (keeping `CloudStorage` symlink targets in place and updating `~/.local/share/chezmoi` symlink to point to the relocated `dotfiles` path).
- **D-06:** `dot_gitconfig.tmpl` must emit `[includeIf "gitdir:..."]` rules for both configured paths and resolved canonical `realpath` targets (handling macOS `CloudStorage` symlinks and paths with spaces cleanly) AND `[includeIf "hasconfig:remote.*.url:..."]` rules for `work_git_domains` (covering `ssh://git@domain:<port>/...`, `git@domain:...`, and `https://...`).
- **D-07:** Support multiple emails/users per context without bloating `chezmoi` prompts: keep `git_email` (global personal default) and `work_email` (`~/.gitconfig-work`), preserve any repo-local `git config --local user.email`, and include an optional unmanaged `[include] path = ~/.gitconfig-local` at the end of `dot_gitconfig.tmpl` so users can add arbitrary extra `includeIf` / identity overrides locally.
- **D-08:** Leave `private_dot_ssh/config.d/bitbucket.tmpl` (`bitbucket-personal`, `bitbucket-sysadmin`, `bitbucket-work`, `bitbucket-company`) untouched.
- **D-09:** Store clean configured root paths in `~/.config/opencode/memory-contexts.json` (mode `0600`) and resolve symlinks (`realpath`) dynamically at runtime inside `wiki-ctx` so newly added symlinks inside `~/projects/work/` work immediately without re-running `chezmoi apply`.

### Fail-Closed Context Router CLI (ISO-03)
- **D-10:** Implement `~/.local/bin/wiki-ctx` as a fail-closed CLI: exit non-zero on unmapped directories (never fall back to `personal` or `work`) and exit non-zero with a clear error when directory path and `git remote` context conflict.
- **D-11:** Exception for OSS forks in `work`: repos hosted on `github.com` cloned inside `~/projects/work/` resolve cleanly as `work` without false conflict errors unless an explicitly private personal host/org pattern matches; conversely, any `work_git_domains` remote inside `~/projects/personal/` always fails closed.
- **D-12:** `wiki-ctx [path]` defaults to `$PWD` and prints `work` or `personal` (exit `0`), with `--json` (structured metadata including `context`, `wiki_dir`, `wiki_url`, `resolved_path`, `match_source`) and `--wiki-dir` (prints the resolved wiki directory directly). `wiki-ctx` must also recognize `work_wiki_dir` and `personal_wiki_dir` directly even if located outside `project_dirs`.

### Anti-Leak Ignore & Pre-Commit Guards (ISO-04)
- **D-13:** Protect `dotfiles` via `dotfiles/.gitignore` + a `dotfiles` `pre-commit` hook, and provide an opt-in helper script (`~/.local/bin/git-memory-guard` or equivalent) for individual repos rather than setting a global `core.hooksPath` that could interfere with third-party repo hooks.
- **D-14:** Deploy a lightweight global `~/.config/git/ignore` (`core.excludesfile` in `dot_gitconfig.tmpl`) blocking only universal local memory scratch/index files (`.mempalace*`, Tantivy/SQLite memory caches, `memory-contexts.json`, `opencode-memory-scratch*`) while keeping `.wiki/` and `static/` unblocked globally so dedicated wiki repositories function normally.

### Claude's Discretion
- Exact shell/Python implementation details for `~/.local/bin/wiki-ctx` (consistent with `dot_local/bin/executable_*` patterns and zero impact on `<120ms` Zsh startup).
- Exact `hasconfig:remote.*.url:` glob syntax verification against Git `2.56+` for custom SSH port URLs and `host/org` prefixes.
- Verification test script layout for `wiki-ctx` edge cases (symlinks with spaces, custom SSH ports, conflicts, unmapped paths).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Chezmoi & Dotfiles Templates
- `.chezmoi.toml.tmpl` — Existing interactive prompt patterns (`promptStringOnce`, comma-separated `ssh_keys`)
- `dot_gitconfig.tmpl` — Global Git config and existing `work_email` `includeIf` block
- `dot_gitconfig-work.tmpl` — Work Git identity include file
- `private_dot_ssh/config.d/bitbucket.tmpl` — Existing multi-profile Bitbucket SSH configuration (must remain intact)
- `.gitignore` — Current repository ignore rules

### Executables & Planning Specs
- `dot_local/bin/executable_get-secret` — Reference style for `dot_local/bin/` executables
- `dot_local/bin/executable_sync-brewfile` — Reference style for `dot_local/bin/` shell scripts
- `.planning/PROJECT.md` — Milestone v3.0 local-only scope and public repo hygiene constraints (no private company/client names or URLs in git)
- `.planning/REQUIREMENTS.md` — `ISO-01`..`ISO-04` and downstream `LOCAL-01`..`VER-02` contracts
- `.planning/ROADMAP.md` — Phase 16 success criteria and Phase 17/18 dependencies

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `dot_local/bin/executable_*`: Existing CLI utilities deployed to `~/.local/bin/` via `chezmoi` executable prefix.
- `dot_gitconfig-work.tmpl`: Existing conditional work identity template already wired to `work_email`.

### Established Patterns
- `.chezmoi.toml.tmpl` uses `promptStringOnce` with empty-string skip semantics and `get . "<var>"` safe access in templates.
- `dotfiles` uses `private_` prefixes for `0600`/`0700` files (`private_dot_config/`).
- No company/client names or private URLs may appear in tracked `dotfiles` files or `.planning/`.

### Integration Points
- `~/.local/share/chezmoi` is currently a symlink to `~/projects/software/dotfiles` and must be updated if `software/` moves under `~/projects/personal/`.
- `wiki-ctx` and `~/.config/opencode/memory-contexts.json` serve as the contract consumed by Phase 17 (`wiki-sync` and context-isolated `.opencode/opencode.jsonc`).

</code_context>

<specifics>
## Specific Ideas

- Initial workstation directory split confirmed by user during discussion: consolidate `~/projects/` into `~/projects/work/` (`tasks` CloudStorage symlink, client/work project directories, training `academy`) and `~/projects/personal/` (`software` including `dotfiles` & personal wiki, `fro`, `python-drawings`, `3d print`).
- Shared Git hosts like `bitbucket.org` host both work client orgs and personal/sysadmin profiles, requiring `host/org` matching support in `work_git_domains` / `personal_git_domains`.

</specifics>

<deferred>
## Deferred Ideas

- Phase 17 (`LOCAL-01`, `LOCAL-02`, `OCMEM-01`, `OCMEM-02`): Local `wiki-sync` hydration, OpenCode V2 `mcp.servers` migration, per-context `.opencode/opencode.jsonc`, and personal wiki runtime wiring (open pending work wiki ADR).
- Phase 18 (`VER-01`, `VER-02`): Automated negative leak audit, `chezmoi apply` idempotency, `<120ms` Zsh check, and docs updates.

</deferred>

---

*Phase: 16-Chezmoi Contexts, Physical Isolation & Router*
*Context gathered: 2026-12-16*
