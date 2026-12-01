# CW Development Memory

This directory is the persistent project handoff and development memory for CW. It is non-normative: canonical specifications, immutable manifests, source code and verified test evidence remain authoritative.

## Active work

- [PostgreSQL persistence prototype](../persistence/postgresql/README.md) — schema, canonical import/export and rollback smoke; database execution and validation pending.

- [Linter and validator TODO](LINTER_TODO.md) — 17 open tasks; static audit complete.

## Current baseline — 2026-11-30

| Component | Version |
| --- | --- |
| CCF | 2.6.0 |
| NodeTypes | 1.19.0 |
| Dependency Rules | 4.4.0 |
| CodeMarkup | 1.1.0 |
| Candidate specification set | CW Core 1.6.0 (unlocked, opt-in) |
| Tooling default | CW Core 1.4.0 (Rulesets 4.2.0) |

## Project invariants

- One truth. Many topologies. No duplicate truth.
- NodeTypes define what exists to present; Rulesets define how it is read; renderers define how it is shown.
- Importers emit CW canonical data only; interpretation is selected after import.
- Entity identity is model-global; Property identity is owner-local.
- Cross-Entity behavioral invocation is Event-mediated; direct Function calls are owner-local.
- No semantic guessing, silent rebinding, mutable historical specification references or unproven readiness.
- CodeMarkup operational transformation and verification belong to the standalone AIGMos Build Tool, not the CW general validator.
- Preserve immutable historical specifications; remove obsolete active tooling only after verification.

## Handoff protocol

At the beginning of a CW development session, read this index and the active task files; verify current repository state and pinned specification versions. Do not rely on stale conversation context over repository evidence.

After each implementation iteration, update the affected task file and progress log with completed work, exact files/commits, commands and actual test results, unresolved findings, decisions and next action. Keep work items open until their acceptance evidence exists. Record specification changes and explicit user decisions separately from proposed changes. Update this index when the active work or baseline changes.

This directory must not become a second normative Ruleset, a duplicate dependency graph or a substitute for test evidence.

## Next action

LINT-001: establish executable regression baseline for the default and opt-in candidate bundles, then LINT-002: consolidate reference resolution.
