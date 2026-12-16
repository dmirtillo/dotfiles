# Phase 16: Chezmoi Contexts, Physical Isolation & Router - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-16
**Phase:** 16-Chezmoi Contexts, Physical Isolation & Router
**Areas discussed:** Prompt .chezmoi.toml.tmpl (ISO-01), Git includeIf & memory-contexts (ISO-02), CLI & precedenza wiki-ctx (ISO-03), Guardie .gitignore & pre-commit (ISO-04), Multi-email/multi-domain impact & physical folder consolidation

---

## Prompt .chezmoi.toml.tmpl (ISO-01)

| Option | Description | Selected |
|--------|-------------|----------|
| Path locale + URL opzionale (Recommended) | Separate `*_wiki_dir` and optional `*_wiki_url` prompts per context | ✓ |
| Solo *_wiki_repo (path o URL) | Single field accepting path or URL | |
| You decide | Claude discretion | |

| Option | Description | Selected |
|--------|-------------|----------|
| Comma-separated + skip pulito (Recommended) | `promptStringOnce` comma-separated lists + safe `get .` template lookups | ✓ |
| Default precompilati nel template | Hardcoded defaults | |
| You decide | Claude discretion | |

| Option | Description | Selected |
|--------|-------------|----------|
| Entrambi (work + personal) (Recommended) | Prompt both `work_git_domains` and `personal_git_domains` optionally | ✓ |
| Solo work_git_domains | Only work domains prompted | |
| You decide | Claude discretion | |

**User's choice:** Path locale + URL opzionale; comma-separated + skip pulito; both `work_git_domains` and `personal_git_domains`.
**Notes:** User requested detailed plain-language explanation of each choice; initial accidental click on question 1 was re-asked and confirmed.

---

## Git includeIf & memory-contexts (ISO-02)

| Option | Description | Selected |
|--------|-------------|----------|
| Sia symlink sia realpath (Recommended) | Generate `gitdir:` rules for configured + canonical paths | |
| Solo realpath risolto | Generate canonical paths only | |
| Sposta davvero + aggiorna symlink (Recommended) | Consolidate `~/projects/` into `~/projects/work/` and `~/projects/personal/` and update `~/.local/share/chezmoi` | ✓ |
| gitdir + hasconfig remote (Recommended) | Combine `gitdir:` (with symlink `realpath`) and `hasconfig:remote.*.url:` for custom-port SSH/domains | ✓ |
| Path puliti + realpath a runtime (Recommended) | Store clean roots in `memory-contexts.json` (`0600`) and resolve symlinks dynamically in `wiki-ctx` | ✓ |

**User's choice:** Single `~/projects/work` and `~/projects/personal` roots with physical reorganization + `~/.local/share/chezmoi` symlink update; `gitdir` + `hasconfig:remote.*.url:` in `dot_gitconfig.tmpl`; runtime `realpath` resolution in `wiki-ctx`.
**Notes:** User requested a visual architectural diagram + workflow & setup overview, plus an impact analysis on existing multi-user/multi-email/multi-domain configs.

---

## CLI & precedenza wiki-ctx (ISO-03)

| Option | Description | Selected |
|--------|-------------|----------|
| Blocca con errore (fail-closed) (Recommended) | Exit non-zero when path and git remote conflict | ✓ |
| GitHub consentito in work (Recommended) | Allow `github.com` OSS repos inside `work/` while blocking private personal hosts in `work/` and any `work_git_domains` in `personal/` | ✓ |
| Plain + --json + --wiki-dir (Recommended) | Default plain context output plus `--json` and `--wiki-dir` flags | ✓ |

**User's choice:** Fail-closed conflict detection, `github.com` allowed inside `work/`, and plain + `--json` + `--wiki-dir` CLI interface.

---

## Guardie .gitignore & pre-commit (ISO-04)

| Option | Description | Selected |
|--------|-------------|----------|
| Global ignore + hook globale sicuro (Recommended) | Global `core.hooksPath` chaining local hooks | |
| Solo su dotfiles + opt-in | Keep `pre-commit` scoped to `dotfiles` + opt-in helper for other repos | ✓ |
| Global ignore leggero + dotfiles .gitignore (Recommended) | Lightweight `~/.config/git/ignore` for universal scratch/index caches + full `dotfiles/.gitignore` | ✓ |

**User's choice:** Opt-in helper + `dotfiles`-scoped `pre-commit` (avoiding global `core.hooksPath`), plus lightweight `~/.config/git/ignore` that leaves `.wiki/` and `static/` unblocked globally.

---

## Multi-email/Multi-domain Impact & Folder Classification

| Option | Description | Selected |
|--------|-------------|----------|
| Default + ~/.gitconfig-local (Recommended) | Keep `git_email` + `work_email`, preserve repo-local emails, and include optional unmanaged `~/.gitconfig-local` | ✓ |
| Domini + prefissi host/org (Recommended) | Support both bare domains and `host/org` prefixes in `*_git_domains` | ✓ |
| Conferma split cartelle (Recommended) | Move work/client/training dirs under `~/projects/work/` and personal dirs under `~/projects/personal/` | ✓ |

**User's choice:** Optional `~/.gitconfig-local` override support, `host/org` prefix matching for shared Git hosts, and confirmed workstation folder classification. Existing SSH Bitbucket profiles remain untouched.

---

## Claude's Discretion

- Implementation details of `~/.local/bin/wiki-ctx` and verification tests.
- Exact Git `hasconfig:remote.*.url:` glob syntax for custom-port SSH URLs and `host/org` matching.

## Deferred Ideas

- Phase 17 (`wiki-sync`, OpenCode V2 `mcp.servers`, per-context `.opencode/opencode.jsonc`, deferred personal wiki runtime).
- Phase 18 (negative leak audit, `chezmoi apply` idempotency, `<120ms` Zsh verification, docs).
