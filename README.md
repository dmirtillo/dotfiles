# dotfiles

Cross-platform development environment configuration managed by [chezmoi](https://www.chezmoi.io/).

**Platforms:** macOS (Apple Silicon/Intel) | Arch Linux | CachyOS | Windows
**Shell:** zsh + antidote + Powerlevel10k (`<120ms` startup)
**AI:** OpenCode V2 + Get Shit Done (GSD) + LiteLLM + isolated `work`/`personal` contexts

![Dotfiles System Architecture](docs/diagrams/architecture-overview.svg)

---

## Documentation

The documentation for this repository is broken out into specific guides:

- [**Installation**](docs/INSTALLATION.md) — Prerequisites, installation steps, configuration prompts, and post-install steps.
- [**Features & Architecture**](docs/FEATURES.md) — Visual diagrams and internals for Zsh startup, Chezmoi pipeline, OpenCode V2 + LiteLLM, and `work`/`personal` isolation.
- [**Tools & Packages**](docs/TOOLS.md) — Complete inventory of CLI tools, AI stack, Craft/Office suite, MCP servers, and `~/.local/bin/` utilities.
- [**System Update Workflow**](docs/system-update-workflow.md) — End-to-end `update()` orchestration and `sync-brewfile` workflow.
- [**Daily Workflow / Cheatsheet**](docs/CHEATSHEET.md) — Common commands, model switching, `wiki-ctx`/`wiki-sync`, and typical edit cycles.
- [**Making Changes**](docs/CONTRIBUTING.md) — Repository structure and how to add dotfiles, aliases, packages, or plugins.
- [**Troubleshooting**](docs/TROUBLESHOOTING.md) — Help with common issues, slow startup times, context isolation, and chezmoi health checks.

---

## Quick Start (macOS / Linux)

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply dmirtillo/dotfiles
```

See [INSTALLATION.md](docs/INSTALLATION.md) for detailed platform-specific instructions.

## Verify Local Isolation

```bash
bash tests/verify-isolation.sh
```

Runs a `$TMPDIR`-sandboxed audit covering 4-profile `chezmoi` portability, `chezmoi apply` idempotency, fail-closed `wiki-ctx`/`wiki-sync` routing, OpenCode V2 `mcp.servers` work/personal separation, repo hygiene, and `<120ms` Zsh startup.
