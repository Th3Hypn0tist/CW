# CW / DWH — PostgreSQL persistence example

This is an illustrative, non-normative logical database schema for persisting CW models in PostgreSQL (schema `cw`). It is not a SQL migration or a CW specification. The actual implementation is maintained in KnowledgeEngine.

![CW / DWH logical database schema v2](CW_DWH_schema_v2.svg)

Machine-readable counterpart: [CW_DWH_schema_v2.json](CW_DWH_schema_v2.json).

## Interpretation baseline

- CCF 2.6.0
- NodeTypes 1.19.0
- Dependency Rules 4.4.0
- [Development snapshot](https://github.com/Th3Hypn0tist/CW/commit/737e5722c76380fb795af918e3a970eff77af67e)

## Storage boundary

Entity and Property remain the canonical semantic core. Specification registries are scoped to the pinned immutable specification set. The full Link value is authoritative in `properties.value`; `links` is a rebuildable derived index of all Link Properties.

The `link_types` dictionary must preserve the open selector vocabulary. A selector starting with `#` references a canonical topology Entity in the owning model; a selector without that prefix is an open literal relation name. A generic Link may introduce a new selector without a new specification set or prior registration. The dictionary is not a closed semantic registry. Its Ruleset reference must agree with the Property's pinned Ruleset.

The diagram is supplied by the author. The JSON includes additional proposed integrity constraints, notably same-specification-set checks, selector preservation and owner-local Property identity. Column types and keys not established in the diagram are intentionally left unspecified or identified as proposed. Nullability and handling of unresolved references require an implementation decision. No executable PostgreSQL DDL has been tested.

**One model. Many topologies. No duplicate truth.**
