---
phase: quick
date: 2026-12-14
status: complete
---

# Quick Task: Install Kiri and replace Colima on macOS

## Task

Install `https://github.com/libracoder/kiri` via Homebrew Cask (`/Applications/Kiri.app`), replace `colima` in `Brewfile` and shell profiles (`zsh` and PowerShell), enable `.kiri.local` domain resolution + `/var/run/docker.sock`, fix broken Docker CLI plugins, and verify container execution via `chezmoi apply`.

## Findings

- `libracoder/kiri` provides both a Desktop App Cask (`libracoder/kiri/kiri`, `v0.3.2`) and a headless formula that conflict with each other. User selected the Desktop App Cask.
- `colima` was installed (`0.10.3`) and stopped, with `DOCKER_HOST` hardcoded in `dot_zshrc.tmpl` and `profile.darwin.ps1.tmpl` overriding Docker contexts. User selected replacing Colima while keeping `~/.colima` data untouched.
- `~/.docker/cli-plugins/` had 16 broken symlinks from removed `/Applications/Docker.app` that blocked `kiri setup` plugin linking.
- Homebrew `docker-compose` (`5.8.1`) installs to `/opt/homebrew/lib/docker/cli-plugins`, requiring `cliPluginsExtraDirs` in `~/.docker/config.json` for `docker compose` to resolve.
- `kiri setup --domains` handles both `/etc/resolver/kiri.local` and `/var/run/docker.sock` (`dev.kiri.docker-socket` LaunchDaemon) in one admin prompt.

## Files changed

- `Brewfile` — added `tap "libracoder/kiri"` and `cask "libracoder/kiri/kiri"`; removed `brew "colima"`.
- `dot_zprofile.tmpl` — appended `$HOME/.kiri/bin` to `PATH` on macOS.
- `dot_zshrc.tmpl` — replaced `colima-start`/`colima-stop` and unconditional Colima `DOCKER_HOST` with `kiri-start`/`kiri-stop`, `$HOME/.kiri/bin` on `PATH`, and conditional `DOCKER_HOST` fallback only when `/var/run/docker.sock` is absent.
- `private_dot_config/powershell/profile.darwin.ps1.tmpl` — mirrored the Kiri `PATH`, conditional `DOCKER_HOST`, and `kiri-start`/`kiri-stop` functions for macOS PowerShell.
- `docs/TOOLS.md` — listed `kiri` under DevOps & Cloud Containers.
- `docs/FEATURES.md` — documented `kiri-start`/`kiri-stop` (macOS) in the Docker aliases row.

## Applied

- Deleted 16 broken `/Applications/Docker.app` symlinks in `~/.docker/cli-plugins/`.
- `brew tap libracoder/kiri && brew install --cask libracoder/kiri/kiri && brew uninstall colima`
- `chezmoi apply ~/.zshrc ~/.zprofile ~/.config/powershell/profile.darwin.ps1`
- Added `"/opt/homebrew/lib/docker/cli-plugins"` to `cliPluginsExtraDirs` in `~/.docker/config.json`.
- `/Applications/Kiri.app/Contents/MacOS/kiri setup --use --no-domains`
- `/Applications/Kiri.app/Contents/MacOS/kiri setup --domains`
