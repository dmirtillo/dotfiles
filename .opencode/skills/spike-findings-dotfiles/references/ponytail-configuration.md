# Ponytail CLI Configuration

## Requirements

- Provide lazy senior developer principles and instructions across supported AI harnesses (Gemini CLI, Antigravity, and OpenCode).
- Extensions and plugins must be installed and managed from upstream sources rather than committed as static vendor files in the dotfiles git repository.

## How to Build It

**Gemini CLI**
Gemini CLI uses a built-in extension manager:

1. Install non-interactively with `--consent`:
```bash
gemini extensions install https://github.com/DietrichGebert/ponytail --consent
```
2. Automatically handled during `chezmoi apply` via `run_onchange_setup-gemini.sh.tmpl`.
3. Verify status with:
```bash
gemini extensions list
```

**OpenCode CLI**
1. Use the upstream V2 server plugin `@dietrichgebert/ponytail@latest`. Do not recreate the retired `ponytail.ts` bridge.
2. Unix setup registers the package. On Windows run `pwsh -File scripts/opencode/setup-windows.ps1` after installing the prerequisites.
3. Check `opencode plugin list` and confirm the skills appear in the client.

**Antigravity CLI**
Handled during setup via:
```bash
agy plugin install https://github.com/DietrichGebert/ponytail
```

## What to Avoid

- Do not commit plugin implementation files or vendor copies into the dotfiles repository.
- Do not track `opencode.json` or `plugins/` in git; manage them via Chezmoi setup scripts and native CLI extension commands.

## Origin

Synthesized from spikes: 015, 016, 041, 042, and OpenCode v2 transition.
