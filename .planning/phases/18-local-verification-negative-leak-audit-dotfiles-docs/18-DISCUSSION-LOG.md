# Phase 18: Local Verification, Negative Leak Audit & Dotfiles Docs - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-16
**Phase:** 18-Local Verification, Negative Leak Audit & Dotfiles Docs
**Areas discussed:** Automated Negative Leak Test (VER-01), Dotfiles Documentation Scope (VER-02)

---

## Automated Negative Leak Test (VER-01)

| Option | Description | Selected |
|--------|-------------|----------|
| Script di verifica riutilizzabile (Recommended) | Track a standalone sandboxed verification script in git so regressions can be tested anytime | ✓ |
| Solo verifica one-shot | Run verification checks once without keeping a script | |

**User's choice:** Keep a reusable git-tracked verification script in the repo.

---

## Dotfiles Documentation Scope (VER-02)

| Option | Description | Selected |
|--------|-------------|----------|
| Aggiorna docs esistenti (Recommended) | Update `README.md`, `docs/INSTALLATION.md`, `docs/FEATURES.md`, `docs/CHEATSHEET.md`, `docs/TROUBLESHOOTING.md` for local env setup only | ✓ |
| Solo README + INSTALLATION | Minimal update limited to README and INSTALLATION | |

**User's choice:** Update all relevant existing docs (`README.md` + `docs/{INSTALLATION,FEATURES,CHEATSHEET,TROUBLESHOOTING}.md`) strictly for local configuration.

---

## Claude's Discretion

- Exact file path and assertion layout for the verification script.
- Exact wording and placement inside existing `docs/*.md`.

## Deferred Ideas

- `LOCAL-02` verification post-ADR (`MEM-FUT-01`).
- Milestone v4.0 (`365-bridge`).
