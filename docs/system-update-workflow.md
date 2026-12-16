# Coherent System Update Workflow

This document defines the unified workflow for updating system packages, `chezmoi` templates, AI runtimes (`OpenCode V2`, `GSD`, `LiteLLM`), and verifying local isolation.

![Toolchain Parity and Coherent System Update Workflow](diagrams/toolchain-update-flow.svg)

## The Orchestrated `update` Function

Running `update` in Zsh (defined in `dot_zshrc.tmpl`) executes the platform-appropriate maintenance sequence cleanly:

1. **Pre-Sync `Brewfile` (macOS)**
   - **Command:** `sync-brewfile`
   - **Why:** Captures any manual `brew install` additions into the tracked `Brewfile` before upgrading.

2. **OS Package Upgrades**
   - **macOS:** `brew update && brew upgrade` (upgrades Homebrew formulae, casks, `opencode`, `zensical`, `rumdl`, `officecli`, etc.).
   - **Arch Linux / CachyOS:** `yay -Syu` / `pacman -Syu`.

3. **Chezmoi Pull & Apply**
   - **Command:** `chezmoi update && chezmoi apply`
   - **Why:** Pulls upstream dotfile changes, re-renders templates, and fires any `run_onchange_*` script whose tracked hash changed (e.g., `Brewfile`/`Pacfile`, `dot_zsh_plugins.txt`, or `run_onchange_setup-opencode.sh.tmpl` regenerating OpenCode V2 `mcp.servers` and context `.opencode/opencode.jsonc`).

4. **Plugin, Toolchain & Proxy Updates**
   - **Zsh Plugins:** `antidote update`
   - **Language Runtimes & GSD:** `mise upgrade` (updates `node`, `python`, `go`, `terraform`, and `@opengsd/gsd-core`).
   - **LiteLLM & Python CLIs:** Upgrades `pipx`/`uv` tools (`litellm`, `markitdown-mcp`, `aws-pricing`), applies `litellm-patch`, and restarts the local proxy (`launchctl kickstart` on macOS or `systemctl --user restart litellm` on Linux).

5. **Post-Sync & Verification**
   - **macOS:** `sync-brewfile` captures any newly added dependencies.
   - **Isolation & Startup Gate:** Run `bash tests/verify-isolation.sh` to verify 4-profile portability, zero cross-context canary leaks, and `<120ms` Zsh startup.

## Managing `sync-brewfile` Drift

`sync-brewfile` (`dot_local/bin/executable_sync-brewfile`) is designed to:
- **Append missing packages** installed on the system but absent from `Brewfile`.
- **Identify orphaned packages** present in `Brewfile` but uninstalled locally.
- **Preserve structure** without overwriting existing comments or section formatting.
