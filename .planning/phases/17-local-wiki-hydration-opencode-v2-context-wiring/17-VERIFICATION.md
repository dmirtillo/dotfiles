---
phase: 17-local-wiki-hydration-opencode-v2-context-wiring
verified: 2026-12-16T17:15:00Z
status: passed
score: 10/10 must-haves verified
---

# Phase 17 Verification: Local Wiki Hydration, OpenCode V2 & Context Wiring

**Status:** PASSED (`LOCAL-01`, `OCMEM-01`, `OCMEM-02` verified; `LOCAL-02` explicitly deferred open point pending work wiki ADR)

## Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | `~/.local/bin/wiki-sync [work|personal|all]` runs strictly on-demand (never invoked by Zsh startup) and reads `WIKI_CTX_CONFIG` or `~/.config/opencode/memory-contexts.json`. | VERIFIED | `dot_local/bin/executable_wiki-sync` deployed via `chezmoi apply` to `~/.local/bin/wiki-sync`; absent from `dot_zshrc.tmpl`; live `~/.local/bin/wiki-sync all` exited `0` skipping unconfigured contexts; `hyperfine -N --warmup 3 "zsh -i -c exit"` measured `90.8 ms ± 11.4 ms`. |
| 2 | For remote-backed wikis (`wiki_url` set): clones if absent, runs `git pull --rebase` when clean, warns & skips on dirty tree unless `--autostash`, warns & exits `0` when offline/unreachable. | VERIFIED | `python3 -m unittest tests/test_wiki_sync.py tests/test_wiki_ctx.py` passed all 18 tests (`test_clones_remote_backed_wiki_if_absent_and_pulls_rebase_when_clean`, `test_dirty_tree_warns_and_skips_unless_autostash`, `test_offline_or_unreachable_remote_warns_and_exits_zero`). |
| 3 | For local-only wikis (`wiki_url` empty): verifies `wiki_dir` exists and is readable without remote git; fails non-zero if missing; `--check` runs `zensical build --strict` when `zensical.toml` is present. | VERIFIED | `test_local_only_personal_wiki_verified_without_remote_sync`, `test_all_skips_unconfigured_while_explicit_unconfigured_fails`, and `test_check_flag_runs_zensical_build_strict_when_config_present` passed in `tests/test_wiki_sync.py`. |
| 4 | `LOCAL-02` (`llm-wiki` runtime selection `dimitritholen` vs `geronimo-iia`) remains open/deferred while `--check` supports `zensical build --strict`. | VERIFIED | `dot_local/bin/executable_wiki-sync` invokes only `zensical build --strict` when `zensical.toml` exists and imposes no `llm-wiki` runtime dependency. |
| 5 | `run_onchange_setup-opencode.sh.tmpl` emits valid OpenCode V2 `mcp.servers.<name>` configuration against `https://opencode.ai/config.json`, deleting legacy flat `config.mcp.<name>`, `enabled` keys, and `config.agent: null`. | VERIFIED | `tests/test_opencode_v2_contexts.sh` verified V2 migration on seeded legacy config, removal of `agent: null`, zero normalization warnings from `opencode --standalone --print-logs --log-level warn debug config`, and live `~/.config/opencode/opencode.json` deployed with `0600`. |
| 6 | Global `~/.config/opencode/opencode.json` enables Productivity (`officecli`, `gridcraft`, `pdfcraft`, `wordcraft`, `deckcraft`, `photocraft`, `vectorcraft`, `markitdown`) + `gsd`, disables `aws-pricing`/`gcp-cost`/`coolify` (`disabled: true`, `pool: false`), and forces any wiki MCP `disabled: true`. | VERIFIED | Verified in `tests/test_opencode_v2_contexts.sh` and live `~/.config/opencode/opencode.json` (`mode=0o600`). |
| 7 | Mapped `work` (`~/projects/work`) and `personal` (`~/projects/personal`) roots receive `0600` `.opencode/opencode.jsonc` (`pool: false`) enabling `aws-pricing`+`gcp-cost` only in `work` and `coolify` only in `personal`. | VERIFIED | `~/projects/work/.opencode/opencode.jsonc` (`0600`, `['aws-pricing', 'gcp-cost']`) and `~/projects/personal/.opencode/opencode.jsonc` (`0600`, `['coolify']`) verified via `tests/test_opencode_v2_contexts.sh` and live filesystem inspection. |
| 8 | `.opencode/opencode.jsonc` generation never writes inside `CloudStorage`/`OneDrive` directories or individual git repositories. | VERIFIED | `tests/test_opencode_v2_contexts.sh` confirmed `CloudStorage` and `.git` root targets were skipped; live `~/projects/work/tasks/.opencode` confirmed absent. |
| 9 | `opencode()` in `dot_zshrc.tmpl` transparently injects `OPENCODE_CONFIG=<local-root>/.opencode/opencode.jsonc --standalone` when invoked inside a symlinked `CloudStorage` directory resolved by `wiki-ctx`. | VERIFIED | `tests/test_opencode_v2_contexts.sh` verified `cd -L "$WORK_ROOT/tasks" && opencode debug config` injected `OPENCODE_CONFIG=$WORK_ROOT/.opencode/opencode.jsonc` and `--standalone`, and real `opencode --standalone debug config` loaded `$WORK_ROOT/.opencode/opencode.jsonc`. |
| 10 | Live `opencode --standalone` config checks, Zsh `<120ms` startup budget, and `pre-commit` template/anti-leak hooks all pass. | VERIFIED | Live `opencode --standalone --print-logs --log-level warn debug config` emitted 0 warnings/errors in `~`, `~/projects/work`, `~/projects/personal`; `hyperfine` measured `90.8 ms`; `pre-commit run` passed all hooks. |

## Requirements Coverage

| Requirement | Status | Notes |
|-------------|--------|-------|
| LOCAL-01 | Complete | `~/.local/bin/wiki-sync` deployed + 6/6 tests in `tests/test_wiki_sync.py` passing. |
| LOCAL-02 | Deferred / Open | Open pending work wiki ADR (`dimitritholen` vs `geronimo-iia`); `zensical build --strict` hook wired via `wiki-sync --check`. |
| OCMEM-01 | Complete | OpenCode V2 `mcp.servers` migration complete and validated against `opencode v2.5.1` (`https://opencode.ai/config.json`). |
| OCMEM-02 | Complete | Context-isolated `.opencode/opencode.jsonc` (`0600`, `pool: false`) deployed at `~/projects/work` and `~/projects/personal` with `CloudStorage` symlink `OPENCODE_CONFIG` support and `90.8 ms` Zsh startup. |
