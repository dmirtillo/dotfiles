# Files Codemap

| Path | Purpose |
|---|---|
| `AGENTS.md` | Repository conventions and rules for AI agents |
| `README.md` | Repository overview, quick start, verification entrypoint |
| `Brewfile` / `Pacfile` / `Winfile` | Cross-OS package manifests (`zensical` + `rumdl` unpinned parity) |
| `.chezmoi.toml.tmpl` | Interactive init prompts for identity, MCPs, wikis, and context roots |
| `dot_zshrc.tmpl` | Interactive Zsh config (`<120ms`), `update()`, `opencode()` CloudStorage wrapper |
| `dot_gitconfig.tmpl` | Default git identity, `includeIf` work routing, `~/.gitconfig-local` tail include |
| `private_dot_config/private_opencode/private_memory-contexts.json.tmpl` | `0600` work/personal context configuration |
| `private_dot_config/private_litellm/config.yaml.tmpl` | Localhost DB-free Vertex AI proxy config (`127.0.0.1:4000`) |
| `run_onchange_setup-opencode.sh.tmpl` | OpenCode V2 `mcp.servers` synthesis + context `.opencode/opencode.jsonc` |
| `dot_local/bin/executable_wiki-ctx` | Fail-closed work/personal context router |
| `dot_local/bin/executable_wiki-sync` | On-demand local wiki hydrator & Zensical strict checker |
| `dot_local/bin/executable_switch-models` | Hot-swaps OpenCode default/pro models (`gemini`, `anthropic`, `xai`) |
| `dot_local/bin/executable_get-secret` | Cross-platform secret retrieval (`Keychain`, `secret-tool`, `pass`, `0600` file) |
| `tests/verify-isolation.sh` | End-to-end `$TMPDIR` isolation, colleague 4-profile, hygiene & `<120ms` suite |
| `docs/diagrams/*.svg` | Architecture and per-tool visual diagrams |
