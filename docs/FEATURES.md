# Features & Architecture

![Dotfiles System Architecture](diagrams/architecture-overview.svg)

## Shell Architecture

![Zsh Startup and Lazy-Loading Architecture](diagrams/zsh-startup.svg)

### Performance Optimizations

Target: **< 120ms** shell startup time (currently ~96ms). Techniques used:

| Optimization | Savings | How |
|---|---|---|
| Powerlevel10k instant prompt | ~200ms | Renders prompt before plugins load |
| Cached `brew shellenv` | ~80ms | Cached to `~/.cache/brew-shellenv.zsh`, regenerates on brew update |
| Cached `fzf --zsh` | ~30ms | Same caching pattern |
| `_cache_eval` helper | ~50ms each | Caches `zoxide init`, `direnv hook`, `thefuck --alias` |
| Deferred compinit | ~250ms | Handled by `use-omz` plugin, not called twice |
| NVM lazy loading | ~400ms | `zsh-nvm` plugin with `NVM_LAZY_LOAD=true` |
| Background SSH key loading | ~11ms | `load_default_ssh_keys &!` |

### Plugin Management (Antidote)

Plugins are listed in `dot_zsh_plugins.txt`. When this file changes, `run_onchange_antidote-bundle.sh` regenerates the static file (`~/.zsh_plugins.zsh`) automatically during `chezmoi apply`.

### Key Aliases

The `.zshrc` template includes ~100 aliases organized by category. Highlights:

| Category | Examples |
|---|---|
| Modern CLI replacements | `ls`=eza, `cat`=bat, `du`=dust, `df`=duf, `ping`=gping, `cd`=zoxide |
| Git | `gst`, `gco`, `gcb`, `glog`, `gwip`, `gundo`, `lg`=lazygit |
| Docker | `d`, `dc`, `dcu`, `dcd`, `dps`, `lzd`=lazydocker, `kiri-start`/`kiri-stop` (macOS) |
| Terraform | `tf`, `tfi`, `tfp`, `tfa`, `tfs` |
| Ansible | `ap`, `apv`, `apc`, `av`, `ave`, `avd`, `al` |
| System update | `update` (brew/yay/pacman + antidote + mise + openspec + litellm) |
| macOS only | `showfiles`, `hidefiles`, `flushdns`, `emptytrash`, `zscaler-start`, `zscaler-kill` |
| Linux only | `flushdns` (systemd-resolve) |

---

## OpenCode + GSD Integration
[Get Shit Done](https://github.com/open-gsd/gsd-core) (GSD) provides AI agent prompts, commands, skills, and workflows for OpenCode.

![AI Architecture: Terminal, OpenCode V2, LiteLLM Proxy and MCP Servers](diagrams/ai-opencode-litellm.svg)

### How It Works

1. **`run_onchange_setup-opencode.sh`** installs GSD globally via `npx @opengsd/gsd-core@latest --opencode --global` and removes obsolete V1 plugin bridges.
2. **Dynamic Configuration:** Rather than tracking static `opencode.json` files in git, `run_onchange_setup-opencode.sh` synthesizes OpenCode V2 `mcp.servers.<name>` configuration, providers, and permissions into `~/.config/opencode/opencode.json` (`0600`) using `chezmoi` variables.
3. **Plugins & Hooks:** Managed directly via native CLI commands (`opencode plugin add`) rather than being versioned in dotfiles, avoiding runtime conflicts across OpenCode versions.

### Model Routing & Providers

Models are configured via Google AI Studio and a local LiteLLM proxy:

| Provider / Model | Route | Usage |
|---|---|---|
| **Gemini 3.8 Flash** | Google AI Studio direct / LiteLLM (`localhost:4000/v1` via Vertex AI) | Fast, high-context generation ($0.75 / $3.75 through Dec 31, 2026; $1.50 / $7.50 starting Jan 1, 2027) |
| **Gemini 4 Carbon** | Google AI Studio direct / LiteLLM (`localhost:4000/v1` via Vertex AI) | Frontier reasoning model; replaces deprecated Gemini 4 Argon ($4.00 / $20.00 per 1M tokens) |
| **Gemini 4 Neon** | Google AI Studio direct / LiteLLM (`localhost:4000/v1` via Vertex AI) | Fast frontier-level engineering & reasoning model ($3.00 / $15.00 per 1M tokens) |
| **Gemini 4 Hydrogen** | Google AI Studio direct / LiteLLM (`localhost:4000/v1` via Vertex AI) | Default primary & small model; fast, efficient multimodal ($1.50 / $7.50 per 1M tokens) |
| **Claude Haiku 5.5** | LiteLLM (`localhost:4000/v1` via Vertex AI) | Lightweight Anthropic fast tier |
| **Claude Sonnet 5.5** | LiteLLM (`localhost:4000/v1` via Vertex AI) | Complex feature implementation, TDD, and code review |
| **Claude Opus 5.5** | LiteLLM (`localhost:4000/v1` via Vertex AI) | Deep architectural reasoning and planning |
| **xAI Grok 4.7** | LiteLLM (`localhost:4000/v1` via Vertex AI) | Fast reasoning and verification |
| **DeepSeek 4.1 Flash** | LiteLLM (`localhost:4000/v1` via Vertex AI MaaS) | High-speed, low-cost reasoning and generation |

### Model Context Protocol (MCP)

OpenCode V2 connects via `mcp.servers.<name>` with strict `work`/`personal` scoping (`pool: false` on context-scoped servers):

- **Global (active everywhere):** `gsd`, `officecli`, Craft suite (`gridcraft`, `pdfcraft`, `wordcraft`, `deckcraft`, `photocraft`, `vectorcraft`), and `markitdown`. Any global wiki MCP stays forced `disabled: true`.
- **`work` only (`~/projects/work/.opencode/opencode.jsonc`):** `gcp-cost` (Google Cloud SKU pricing) and `aws-pricing` (AWS Pricing API), disabled globally.
- **`personal` only (`~/projects/personal/.opencode/opencode.jsonc`):** `coolify`, disabled globally.

### Work / Personal Context Isolation

![Work and Personal Context Isolation, Wiki Sync and Git Routing](diagrams/context-isolation.svg)

Local `work` and `personal` environments are physically separated without hardcoding private employer or URL data in git:

- **`~/.config/opencode/memory-contexts.json` (`0600`):** Generated by `chezmoi` from local prompt values (`work_*`, `personal_*`).
- **`~/.local/bin/wiki-ctx`:** Fail-closed context router resolving canonical `realpath` (including shallow `CloudStorage` symlinks) and git remotes (including custom-port `ssh://` URLs and `host/org` rules). Exits non-zero on unmapped directories or context conflicts (`github.com` OSS forks remain allowed in `work` unless matching an explicit personal rule).
- **`~/.local/bin/wiki-sync`:** On-demand wiki hydration/sync (`work|personal|all`, `--autostash`, `--check` for `zensical build --strict`) that never runs at Zsh startup.
- **ECC on Windows:** [sync-ecc.ps1](../scripts/opencode/sync-ecc.ps1) clones [ECC main](https://github.com/affaan-m/everything-claude-code) under `~/.local/share/ecc`, builds its V2 hooks from the OpenCode lockfile and imports skills, agents and `/ecc/` commands. Three offensive reconnaissance and vulnerability hunting skills are excluded. The adapter preserves agent prompts, inherits the active model and adds shell/edit denials for unavailable tools. Claude-specific tools and optional integrations are not provisioned automatically. Standard hooks run in the shared service; the loader omits automatic permission approval. Strict formatting and type checks are off by default.
- **Updating ECC:** From this checkout run `pwsh -File scripts/opencode/sync-ecc.ps1 -Update`, then `/reload` in OpenCode to reload the compiled module and `pwsh -File tests/windows-targets.ps1 -Installed` to compare catalogs. Updates trust upstream executable code; review changes before updating on managed hosts. Keep personal extensions outside the generated `skills/ecc`, `agents/ecc` and `commands/ecc` directories. The script prints a backup path for each replacement. Unix keeps its existing setup.
- **OpenCode Desktop and TUI:** Both use the [wiki-context server plugin](../scripts/opencode/wiki-context.mjs). Unix setup embeds it; on Windows chezmoi deploys it and the same Python router directly. The plugin checks the session directory and routing again on context and compaction. Missing mappings, overlapping wikis or a moved session suppress injection. This supplies instructions, not a permissions boundary. Unix setup generates scoped wiki permissions separately; Windows does not grant them automatically.
- **Windows setup:** Install OpenCode Desktop, Git, Python 3.9+, Node 24+ and `npm install -g @opengsd/gsd-core`. After `chezmoi diff` and `chezmoi apply`, run `pwsh -File scripts/opencode/setup-windows.ps1` once from this checkout. It uses the bundled CLI to add missing Ponytail and GSD registrations. Existing registrations are retained; check that both plugins appear and GSD connects. Test the router with `python -I "$HOME/.config/opencode/wiki-ctx.py" --json`; an empty wiki directory intentionally disables injection. Verify with `node --test tests/wiki-context.test.mjs` and `python -B -m unittest discover -s tests -p test_wiki_ctx.py`. No ECC links, cloud MCPs or Unix wiki-sync daemon are installed on Windows.
- **`CloudStorage` Symlink Safety:** `.opencode/opencode.jsonc` is never written inside `CloudStorage`/`OneDrive` folders or individual `.git` repositories. When launching `opencode` inside a symlinked `CloudStorage` directory, the `opencode()` shell wrapper transparently passes `OPENCODE_CONFIG=<local-root>/.opencode/opencode.jsonc --standalone`.
- **Git Routing & Anti-Leak Guards:** `dot_gitconfig.tmpl` emits `includeIf` rules (`gitdir:` + `hasconfig:remote.*.url:`) for `~/.gitconfig-work`, loads optional unmanaged `~/.gitconfig-local`, enforces universal scratch ignores via `~/.config/git/ignore`, and pairs with `pre-commit` + opt-in `git-memory-guard`.

### Updating GSD

```bash
chezmoi apply
```

This triggers the setup script to run `npx @opengsd/gsd-core@latest` again, ensuring you have the latest features and fixes.

---

## How Chezmoi Works

![Chezmoi Provisioning and Template Pipeline](diagrams/chezmoi-pipeline.svg)

### Naming Conventions

Files in this repo use special prefixes that chezmoi interprets during deployment:

| Prefix/Suffix | Effect | Example |
|---|---|---|
| `dot_` | Deployed as `.` | `dot_zshrc` -> `~/.zshrc` |
| `private_` | Sets restrictive permissions (`0700` for dirs, `0600` for files) | `private_dot_ssh/` -> `~/.ssh/` |
| `.tmpl` | Processed as a Go template before deploying | `dot_zshrc.tmpl` -> rendered `~/.zshrc` |
| `run_onchange_` | Script that runs when its tracked hash changes | `run_onchange_install-packages.sh.tmpl` |

### Go Templates

Template files (`.tmpl`) use Go's `text/template` syntax. Chezmoi provides built-in variables:

| Variable | Description | Example Values |
|---|---|---|
| `.chezmoi.os` | Operating system | `darwin`, `linux`, `windows` |
| `.chezmoi.arch` | CPU architecture | `amd64`, `arm64` |
| `.chezmoi.hostname` | Machine hostname | `MacBook-Pro` |
| `.chezmoi.username` | Current user | `dmirtillo` |
| `.chezmoi.sourceDir` | Path to chezmoi source | `~/.local/share/chezmoi` |

User-defined data from `.chezmoi.toml.tmpl` is accessed as `.git_name`, `.git_email`, `.ssh_keys`, etc.

**Example** — OS-specific alias in `dot_zshrc.tmpl`:
```
{{ "{{" }} if eq .chezmoi.os "darwin" -{{ "}}" }}
alias localip='ipconfig getifaddr en0'
{{ "{{" }} else -{{ "}}" }}
alias localip='hostname -I | awk "{print \$1}"'
{{ "{{" }} end -{{ "}}" }}
```

### run_onchange Scripts

Scripts prefixed with `run_onchange_` execute automatically when a tracked dependency changes. The dependency is tracked via a hash comment in the script:

```bash
# chezmoi:template:hash {{ "{{" }} include "Brewfile" | sha256sum {{ "}}" }}
```

This means the script re-runs only when the Brewfile content changes — not on every `chezmoi apply`.

---
