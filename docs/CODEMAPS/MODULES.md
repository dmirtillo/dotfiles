# Modules Codemap

| Module | Purpose | Location |
|---|---|---|
| Chezmoi Config | Interactive prompt template & platform exclusions | `.chezmoi.toml.tmpl`, `.chezmoiignore`, `.chezmoiremove` |
| Bootstrapping | Hash-triggered setup scripts | `run_once_*.tmpl`, `run_onchange_*.tmpl` |
| Shell Runtime | `<120ms` Zsh, Antidote plugins, P10k, Zprofile | `dot_zshrc.tmpl`, `dot_zsh_plugins.txt`, `dot_zprofile.tmpl`, `dot_p10k.zsh` |
| Core Configs | Git, SSH, Ghostty, Mise, LiteLLM, OpenCode, TmuxAI, PowerShell | `private_dot_config/`, `dot_gitconfig.tmpl`, `private_dot_ssh/` |
| Local CLIs | Context routing, wiki sync, secrets, model switching, guards | `dot_local/bin/` |
| Package Parity | OS-native package manifests | `Brewfile`, `Pacfile`, `Winfile` |
| Verification | `$TMPDIR` isolation, canary audit, colleague simulation, leak guard | `tests/`, `scripts/` |
| System Services | macOS LaunchAgents & Linux systemd user units | `private_Library/`, `private_dot_config/systemd/` |
