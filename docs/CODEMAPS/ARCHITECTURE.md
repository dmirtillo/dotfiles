# Architecture Codemap

**Entry Points:** `chezmoi init` / `chezmoi apply`, `dot_zshrc.tmpl`

![Dotfiles System Architecture](../diagrams/architecture-overview.svg)

## Architecture Flow

```text
[chezmoi repo]
  ├── .chezmoi.toml.tmpl + get-secret ──▶ ~/.config/chezmoi/chezmoi.toml
  ├── dot_*.tmpl / private_dot_*      ──▶ ~/.zshrc, ~/.gitconfig*, ~/.config/*
  ├── dot_local/bin/executable_*      ──▶ ~/.local/bin/{wiki-ctx,wiki-sync,switch-models,...}
  └── run_onchange_*.tmpl             ──▶ OS packages (Brewfile/Pacfile), Antidote, OpenCode V2
```

## Key Subsystems & Diagrams
- **Chezmoi Pipeline:** [`docs/diagrams/chezmoi-pipeline.svg`](../diagrams/chezmoi-pipeline.svg)
- **Zsh `<120ms` Startup:** [`docs/diagrams/zsh-startup.svg`](../diagrams/zsh-startup.svg)
- **AI Stack (OpenCode V2, LiteLLM, TmuxAI, MCPs):** [`docs/diagrams/ai-opencode-litellm.svg`](../diagrams/ai-opencode-litellm.svg)
- **Work / Personal Context Isolation:** [`docs/diagrams/context-isolation.svg`](../diagrams/context-isolation.svg)
- **Toolchain Parity & Updates:** [`docs/diagrams/toolchain-update-flow.svg`](../diagrams/toolchain-update-flow.svg)
