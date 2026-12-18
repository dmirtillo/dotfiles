# Installation Guide

## Prerequisites
### All Platforms

- **Git** (installed by default on macOS; `sudo pacman -S git` on Arch; comes with Git for Windows)
- **zsh** (default on macOS; `sudo pacman -S zsh` on Arch)

### macOS

- **Xcode Command Line Tools** — required for git and compilers:
  ```bash
  xcode-select --install
  ```

### Arch Linux / CachyOS

- **Base development tools:**
  ```bash
  sudo pacman -S base-devel git zsh
  ```
- **yay** (AUR helper, recommended for antidote and other AUR packages):
  ```bash
  # If not already installed (CachyOS ships yay by default)
  sudo pacman -S yay
  ```
- **antidote** (zsh plugin manager):
  ```bash
  yay -S zsh-antidote
  ```

### Windows

- **Chocolatey** — package manager for Windows. Install from [chocolatey.org](https://chocolatey.org/install)
- **Git for Windows:**
  ```powershell
  choco install git
  ```

---

## Installation
### macOS

The fastest path — a single command installs chezmoi, clones this repo, prompts for your config, and deploys everything:

```bash
# Install Xcode CLT first (if not already done)
xcode-select --install

# Install chezmoi + clone + configure + apply (all in one)
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply dmirtillo/dotfiles
```

**Alternative** if you already have Homebrew:

```bash
brew install chezmoi
chezmoi init --apply dmirtillo/dotfiles
```

### Arch Linux / CachyOS

```bash
# 1. Install chezmoi
sudo pacman -S chezmoi

# 2. Install antidote (from AUR)
yay -S zsh-antidote

# 3. Clone, configure, and apply
chezmoi init --apply dmirtillo/dotfiles

# 4. Set zsh as default shell (if not already)
chsh -s $(which zsh)
```

### Windows

```powershell
# 1. Install chezmoi
choco install chezmoi
# OR: winget install twpayne.chezmoi

# 2. Clone, configure, and apply
chezmoi init --apply dmirtillo/dotfiles
```

### Universal One-Liner (Any Platform)

If chezmoi is not packaged for your system, this works everywhere:

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply dmirtillo/dotfiles
```

This downloads the chezmoi binary to `./bin/chezmoi` and runs it.

---

## What Happens During Install
When you run `chezmoi init --apply`, the following happens automatically in order:

1. **Clone** — chezmoi clones this repo to `~/.local/share/chezmoi/`
2. **Prompt** — you are asked for your personal configuration (see [Configuration Prompts](#configuration-prompts))
3. **Render templates** — `.tmpl` files are processed with your config + OS detection
4. **Deploy files** — rendered files are written to `$HOME`:
   - `~/.zshrc`, `~/.zprofile`, `~/.p10k.zsh` (shell config)
   - `~/.gitconfig` (with your name/email)
   - `~/.vimrc` (with platform-correct fzf path)
   - `~/.ssh/config` (with private permissions)
   - `~/.config/opencode/` (OpenCode agent config)
   - `~/.zsh_plugins.txt` (antidote plugin list)
5. **Install GSD** — Get Shit Done agentic framework is installed globally via `npx`
6. **Run setup scripts** (in order):
   - `install-packages.sh` — runs `brew bundle install` (macOS) or prints guidance (Linux)
   - `setup-opencode.sh` — installs OpenCode plugin SDK and Get Shit Done globally
   - `antidote-bundle.sh` — regenerates the antidote static plugins file

---

## Configuration Prompts
On first run, chezmoi prompts for these values. They are stored in `~/.config/chezmoi/chezmoi.toml` and not asked again unless you re-run `chezmoi init`. Every context/integration prompt accepts an empty value to skip cleanly.

| Prompt | Description | Example |
|---|---|---|
| **Git user name** | Used in `~/.gitconfig` | `Alex Example` |
| **Git email address** | Default personal email in `~/.gitconfig` | `alex@example.org` |
| **Git work email address** | Used in `~/.gitconfig-work` via `includeIf`. Leave empty to skip. | `alex@work-example.com` |
| **SSH key filenames** | Keys in `~/.ssh/keys/` to auto-load on shell startup. Comma-separated. | `my-key.key,work-key.key` |
| **Bitbucket SSH key filenames** | Optional keys in `~/.ssh/keys/` for `personal`, `sysadmin`, and `company` profiles. | `bb-personal.key` |
| **Google Cloud project / location** | Sets `GOOGLE_CLOUD_PROJECT` / `GOOGLE_CLOUD_LOCATION` (defaults to `global` in LiteLLM). | `my-gcp-project` / `global` |
| **AWS Profile for MCP** | Enables `aws-pricing` MCP in the `work` OpenCode context. Leave empty to skip. | `work-readonly` |
| **Coolify URL for MCP** | Enables `coolify` MCP in the `personal` OpenCode context. Leave empty to skip. | `https://cool.example.com` |
| **Work / Personal wiki directories** | Local paths (`work_wiki_dir`, `personal_wiki_dir`) for `wiki-ctx` / `wiki-sync`. | `~/projects/work/wiki` |
| **Work / Personal wiki remote URLs** | Optional Git remotes (`work_wiki_url`, `personal_wiki_url`). Leave empty for local-only. | `ssh://git@git.example.com:2222/team/wiki.git` |
| **Work / Personal project root dirs** | Comma-separated roots (`work_project_dirs`, `personal_project_dirs`) for physical isolation. | `~/projects/work` |
| **Work / Personal git domains** | Comma-separated hosts or `host/org` prefixes (`work_git_domains`, `personal_git_domains`). | `git.example.com,bitbucket.org/work-org` |

### Local Project Directory Layout

Keep work and personal checkouts physically separated under separate roots (configurable via `work_project_dirs` / `personal_project_dirs`):

```text
~/projects/
├── work/       # work repos, optional CloudStorage symlinks, work .opencode/opencode.jsonc
└── personal/   # personal repos, dotfiles, personal .opencode/opencode.jsonc
```

For extra per-client emails or custom `includeIf` rules without expanding `chezmoi` prompts, create an unmanaged `~/.gitconfig-local` file — `dot_gitconfig.tmpl` includes it at the end.

### Reconfiguring Later

To change your answers or populate newly added prompts:

```bash
chezmoi init
```

This re-runs the prompts (pre-filled with your current values) and regenerates `~/.config/chezmoi/chezmoi.toml`. Then apply:

```bash
chezmoi apply
```

### Pre-Filling Config (Skip Prompts)

If you want to automate setup without interactive prompts (e.g., in a script or CI), create `~/.config/chezmoi/chezmoi.toml` before running `chezmoi apply`:

```toml
[data]
  git_name = "Your Name"
  git_email = "your.email@example.org"
  work_email = ""
  ssh_keys = ""
  bitbucket_personal_key = ""
  bitbucket_sysadmin_key = ""
  bitbucket_company_key = ""
  gcloud_project = ""
  gcloud_location = ""
  aws_profile = ""
  coolify_url = ""
  work_wiki_dir = ""
  work_wiki_url = ""
  personal_wiki_dir = "~/projects/personal/wiki"
  personal_wiki_url = ""
  work_project_dirs = ""
  personal_project_dirs = "~/projects/personal"
  work_git_domains = ""
  personal_git_domains = "github.com/your-handle"
```

---

## Post-Install Steps
### All Platforms

1. **Open a new terminal** to load the updated shell configuration.
2. **Run `p10k configure`** if the Powerlevel10k wizard appears.
3. **Copy SSH keys** to `~/.ssh/keys/` (the directory is not created automatically — you need your actual key files).
4. **Verify local isolation** by running `bash tests/verify-isolation.sh` from the `dotfiles` source directory (`$(chezmoi source-path)`).

### macOS

5. **Review installed packages** — the Brewfile installs formulae (including `zensical` and `rumdl`), casks, and VS Code extensions. Some casks may require manual approval in System Settings > Privacy & Security.
6. **Some apps require manual installation** — see the Brewfile comments for apps not available via Homebrew.

### Arch Linux / CachyOS

5. **Install packages from `Pacfile`** (includes `zensical`, `rumdl`, `opencode`, `litellm`, and CLI parity tools):

   ```bash
   yay -S --needed --noconfirm $(sed 's/[[:space:]]*#.*//' Pacfile | awk 'NF')
   ```

   On headless servers without a GUI, filter out `# @gui` lines with `grep -v '#.*@gui'` before `sed`.

### Windows

5. **Windows base** — `chezmoi apply` deploys the PowerShell profiles, Git, Vim and OpenCode settings. Its package script reads `Winfile` and checks for missing executables before using Chocolatey or WinGet. Native Windows keeps existing SSH and Zsh files untouched. Application preferences are only managed where a corresponding dotfile exists.

6. **OpenSSH** — `Winfile` includes Windows Client and Server capabilities. The installer checks the native binaries and `sshd` service registration. Service startup is a separate decision. Windows may create an inbound firewall rule on first installation. Existing Chocolatey installations are left alone.

7. **Optional apps** — `Winfile.apps.config` combines the remaining selected Chocolatey apps with the base by keeping them in a separate, opt-in manifest. Review the list, especially shell extensions and developer tools. To install the entire optional set, run `choco install .\Winfile.apps.config` from this checkout in an elevated terminal. Use `choco install <id>` for individual packages. Neither command runs during `chezmoi apply`. This inventory omits driver bundles, runtime dependencies, OS components, duplicate installers, CUDA and Ollama. Chocolatey can still install dependencies required by selected apps. No uninstall is triggered by removing a manifest entry.

8. **WinGet supplement** — `winget import -i .\Winfile.winget.json --ignore-versions --no-upgrade` installs Flameshot, dust, CopyQ, lazygit and Czkawka GUI on demand. Avoid reinstalling apps already managed by a different package manager. The two optional manifests describe a fresh installation. [Kiri](https://github.com/libracoder/kiri/releases) ships a separate Windows MSI and uses WSL 2. Verify with `docker --context kiri version`.

9. **Editors** — install VS Code for `code --wait`. See the [Neovim starter exercise](desktop/neovim-prima-prova.md). The Windows theme comes directly from `catppuccin/nvim` via chezmoi.

---
