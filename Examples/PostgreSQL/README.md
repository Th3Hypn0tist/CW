# CW / DWH — PostgreSQL persistence example

This is an illustrative, non-normative logical database schema for persisting CW models in PostgreSQL (schema `cw`). It is not a SQL migration or a CW specification. The implementation belongs to KnowledgeEngine, not CW.

![CW / DWH logical database schema](CW_DWH_schema_corrected.svg)

The machine-readable example is [CW_DWH_schema_corrected.json](CW_DWH_schema_corrected.json).

## Interpretation baseline

- CCF 2.6.0
- NodeTypes 1.19.0
- Dependency Rules 4.4.0
- Development snapshot: [737e5722c76380fb795af918e3a970eff77af67e](https://github.com/Th3Hypn0tist/CW/commit/737e5722c76380fb795af918e3a970eff77af67e)

The JSON preserves the original example's provenance and design assumptions (its observed_git_tree_sha field records the development commit SHA); its statement that no repository was modified refers to preparation of the original proposal, not publication here.

## Storage boundary

Entity and Property remain the canonical semantic core. The full Link value is authoritative in `properties.value`; `links` is a rebuildable, read-only derived index of all Link Properties. A selector starting with `#` references a canonical topology Entity; a selector without that prefix is an open literal relation name. Interpret both using the applicable pinned Ruleset, never by guessing. There is no separate canonical topology edge store.

Column types and keys not established in the source diagram are intentionally unspecified. The example has not been validated as executable PostgreSQL DDL. It does not impose PostgreSQL or this physical layout on CW consumers.

**One model. Many topologies. No duplicate truth.**
