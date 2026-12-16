# Phase 17: Local Wiki Hydration, OpenCode V2 & Context Wiring - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-16
**Phase:** 17-Local Wiki Hydration, OpenCode V2 & Context Wiring
**Areas discussed:** Comportamento wiki-sync (LOCAL-01), OpenCode V2 & Cloud MCP (OCMEM-01), .opencode/opencode.jsonc & Symlink (OCMEM-02), Confine LOCAL-02 aperto/differito

---

## Comportamento wiki-sync (LOCAL-01)

| Option | Description | Selected |
|--------|-------------|----------|
| Comando esplicito wiki-sync (Recommended) | Explicit `wiki-sync [work|personal|all]` CLI without Zsh auto-start | ✓ |
| Auto-sync in background Zsh | Background `&!` sync on shell startup | |
| Avvisa su dirty + --autostash (Recommended) | Warn and skip pull if uncommitted changes exist unless `--autostash` is passed; graceful offline fallback | ✓ |
| Sempre pull --rebase --autostash | Automatic autostash on every pull | |

**User's choice:** Explicit `wiki-sync` CLI, safe dirty-tree warning with opt-in `--autostash`, graceful offline and local-only handling.

---

## OpenCode V2 & Cloud MCP (OCMEM-01)

| Option | Description | Selected |
|--------|-------------|----------|
| AWS/GCP in work, Coolify in personal (Recommended) | Disable cloud/infra MCPs globally; enable `aws-pricing`+`gcp-cost` in `work` and `coolify` in `personal` | ✓ |
| Mantieni attivi globalmente | Keep `aws-pricing` and `gcp-cost` active globally | *(initially selected, then revised)* |
| Specifica manuale | Custom split specified by user | ✓ |

**User's choice:** User initially selected global cloud MCPs, then revised to enforce per-context MCP separation:
- **Global:** productivity (`officecli`, Craft suite, `markitdown`) + `gsd`
- **`work` only:** `aws-pricing`, `gcp-cost`
- **`personal` only:** `coolify`

---

## .opencode/opencode.jsonc & Symlink (OCMEM-02)

| Option | Description | Selected |
|--------|-------------|----------|
| Solo radici locali, mai in OneDrive (Recommended) | Deploy `.opencode/opencode.jsonc` only at local `work`/`personal` roots, never inside synced cloud folders | ✓ |
| Anche dentro CloudStorage/OneDrive | Place config files inside synced CloudStorage parent dirs | |

**User's choice:** Local context roots only, never writing config files into synced CloudStorage directories.

---

## Confine LOCAL-02 aperto/differito

| Option | Description | Selected |
|--------|-------------|----------|
| Tieni aperto fino ad ADR (Recommended) | Defer `llm-wiki` runtime choice until work wiki ADR completes | ✓ |

**User's choice:** Keep `LOCAL-02` deferred/open while completing `LOCAL-01`, `OCMEM-01`, and `OCMEM-02`.

---

## Claude's Discretion

- Symlinked `CloudStorage` invocation handling for `.opencode/opencode.jsonc` without writing inside `CloudStorage`.
- Template vs script generation strategy for context `.opencode/opencode.jsonc` overrides.

## Deferred Ideas

- `LOCAL-02` (`MEM-FUT-01`): `llm-wiki` runtime selection pending work wiki ADR.
- Milestone v4.0 (`365-bridge`): unblocked by `OCMEM-01`.
