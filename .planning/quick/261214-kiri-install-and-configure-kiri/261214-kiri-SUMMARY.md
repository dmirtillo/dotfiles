---
phase: quick
quick_id: 261214-kiri
status: complete
date: 2026-12-14
---

# Summary: Install and configure Kiri on macOS

## Outcome

Kiri (`0.3.2`) is installed as the default macOS container runtime replacing Colima, with Docker CLI, Compose, Buildx, `.kiri.local` DNS, `/var/run/docker.sock`, and chezmoi dotfiles all configured and verified.

## Done

1. **Cleaned broken Docker Desktop plugins:** removed 16 dangling `/Applications/Docker.app` symlinks from `~/.docker/cli-plugins/`.
2. **Installed Kiri & removed Colima:** tapped `libracoder/kiri`, installed cask `libracoder/kiri/kiri` (`0.3.2`), uninstalled `colima` (and autoremoved `lima`).
3. **Updated dotfiles (`073b5e9`):** updated `Brewfile`, `dot_zprofile.tmpl`, `dot_zshrc.tmpl`, `private_dot_config/powershell/profile.darwin.ps1.tmpl`, `docs/TOOLS.md`, and `docs/FEATURES.md`; applied with `chezmoi apply`.
4. **Configured Kiri & Docker plugins:** ran `kiri setup --use --no-domains` and `kiri setup --domains` (setting `kiri` default context, `dev.kiri.daemon` LaunchAgent, `/etc/resolver/kiri.local`, `/var/run/docker.sock`, and `dev.kiri.docker-socket` LaunchDaemon) and added `/opt/homebrew/lib/docker/cli-plugins` to `cliPluginsExtraDirs` in `~/.docker/config.json`.

## Verification

- `kiri doctor`: all checks `ok` (`engine`, `docker`, `http`, `https`, `storage`, `names`).
- `docker run --rm alpine echo hello`: returned `hello`.
- `env -u DOCKER_HOST zsh -l -i -c 'which kiri; docker context show; docker ps; docker compose version; docker buildx version'`: resolved `~/.kiri/bin/kiri`, active context `kiri`, Docker Compose `5.8.1`, Buildx `v0.38.1`.
- `hyperfine -N --warmup 3 'zsh -i -c exit'`: `75.5 ms` mean startup (budget `<120 ms`).
- PowerShell `profile.darwin.ps1`: AST syntax parsed cleanly via `pwsh`.
