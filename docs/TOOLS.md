# Tools & Packages

This repository installs and configures a consistent, unpinned ("always latest") toolchain across macOS (`Brewfile`), Arch Linux / CachyOS (`Pacfile`), and Windows (`Winfile`).

![Toolchain Parity and Coherent System Update Workflow](diagrams/toolchain-update-flow.svg)

## Terminal, Shell & Multiplexer
- **Terminal:** `Ghostty` (`private_dot_config/ghostty/config.tmpl`) — fixed Catppuccin Mocha dark theme, auto-attaches `tmux new-session -A -s main` using OS-specific absolute paths. See the [cross-platform UI study](desktop/README.md).
- **Shell & Prompt:** `zsh`, `antidote` (static bundle), `Powerlevel10k` (instant prompt) on macOS/Linux; `oh-my-posh` + PowerShell profiles on Windows.
- **Multiplexer & AI Companion:** `tmux` + `TmuxAI` (`private_dot_config/private_tmuxai/config.yaml.tmpl`) operating in `observe` mode over visible panes.

## Core CLI Tools
- **Modern Replacements:** `eza` (`ls`), `bat` (`cat`), `dust` (`du`), `duf` (`df`), `gping` (`ping`), `zoxide` (`cd`), `procs` (`ps`)
- **Search & Navigation:** `fd`, `ripgrep`, `fzf`, `tree`
- **System Monitoring:** `btop`, `htop`, `bottom`
- **Archives & Utilities:** `jq`, `yq`, `tldr`, `thefuck`, `direnv`, `sevenzip` (7-Zip), `hyperfine` (shell startup benchmarking)
- **Documentation & Markdown:** `zensical` (static site generator, unpinned in `Brewfile` & `Pacfile`), `rumdl` (Markdown linter/formatter, unpinned in `Brewfile` & `Pacfile`)

## DevOps & Cloud
- **Containers:** `docker`, `kiri` (macOS container runtime), `lazydocker`, `helm`, `kubernetes-cli`, `minikube`, `skaffold`
- **Infrastructure as Code:** `ansible`, `packer`, `terraform` (via `mise`)
- **Cloud Providers:** `awscli`, `azure-cli`, `gcloud-cli`, `localstack-cli`

## Languages & Runtimes
- **Toolchain Manager:** `mise` (`private_dot_config/mise/config.toml.tmpl`) managing `node` (lts), `python` (latest), `go` (latest), `terraform` (latest), and `npm:@opengsd/gsd-core` (latest) via `mise --shims`.
- **Python:** `python`, `uv`, `pipx`, `pytest`, `ruff`, `mypy`, `black`
- **Java:** `openjdk`, `maven`, `groovy`, `jenv`
- **Node & JavaScript:** `node` (via `mise`), `npm`, `bun`

## Git, Security & Custom Local Binaries (`~/.local/bin/`)
- **Version Control:** `git`, `lazygit`, `gh`, `git-filter-repo`, `pre-commit`
- **`wiki-ctx`:** Fail-closed work/personal context router resolving canonical `realpath`, `CloudStorage` symlinks, and Git `origin` remotes.
- **`wiki-sync`:** On-demand local wiki hydrator/sync (`work|personal|all`, `--autostash`, `--check` for `zensical build --strict`).
- **`git-memory-guard`:** Opt-in pre-commit hook installer blocking accidental commits of `.wiki/`, `.mempalace/`, or local memory artifacts.
- **`get-secret`:** Cross-platform secret reader/writer (`$SECRET_FILE_DIR`, macOS Keychain, Linux Secret Service `secret-tool`, or `pass`).
- **`switch-models`:** Hot-swaps OpenCode active default/pro models (`gemini`, `anthropic`, `xai`, `status`).
- **`litellm-patch`:** Applies local compatibility patches to the `litellm` installation during `update`.
- **`sync-brewfile`:** Keeps `Brewfile` synchronized with locally installed Homebrew packages without clobbering structure.

## AI Runtimes, Proxy & MCP Servers
- **Runtimes:**
  - `opencode`: OpenCode V2 CLI/runtime (`~/.config/opencode/opencode.json` + per-context `.opencode/opencode.jsonc`).
  - `litellm`: Local DB-free proxy bound to `127.0.0.1:4000` (LaunchAgent on macOS, systemd user unit on Linux), routing Claude 5.5, Gemini 4, xAI Grok 4.7, and DeepSeek 4.1 Flash via `gcloud` ADC.
- **Global MCP Servers (`mcp.servers`):**
  - `gsd`: Get Shit Done MCP server (`gsd-mcp-server --no-prompts`).
  - `officecli`: Document manipulation binary (`.docx`, `.xlsx`, `.pptx`) with `OFFICECLI_SKIP_UPDATE=1` during provisioning.
  - **Craft Suite:** `gridcraft`, `pdfcraft`, `wordcraft`, `deckcraft`, `photocraft`, `vectorcraft`.
  - `markitdown`: Microsoft document conversion server (`markitdown-mcp` on Python 3.14).
- **Context-Scoped MCP Servers (`pool: false`, disabled globally):**
  - **`work` only:** `gcp-cost` (`GOOGLE_CLOUD_PROJECT`) and `aws-pricing` (`aws_profile`).
  - **`personal` only:** `coolify` (`${coolify_url}/mcp` with `COOLIFY_MCP_TOKEN`).
- **Media Tools:** `losslesscut-bin` (lossless video editor)

For the exact package list see `Brewfile` (macOS), `Pacfile` (Arch Linux), `Winfile` (automatic Windows base), `Winfile.apps.config` (optional Chocolatey applications) and `Winfile.winget.json` (optional WinGet supplement).
