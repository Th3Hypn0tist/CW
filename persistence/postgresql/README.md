# CW PostgreSQL persistence — 0.1.0

Prototype. New NodeTypes, Property Types, Rulesets and topology selectors are data, never DDL. Topic, Person and Project are #ABS abstractions, not SQL tables.

```text
cw
├── specification_artifacts
├── specification_sets
├── node_types
├── property_types
├── property_keys
├── topology_types
├── models
├── entities       (model_id, canonical address → internal id)
├── properties     (entity_id, property_key_id → type, ruleset, value)
└── topologies     (entity_id, property_key_id → selector, endpoints)
```

Authority: CCF 2.6.0 / NodeTypes 1.19.0 / Rulesets 4.2.0, pinned by CW Core 1.4.0. Exact Rulesets blob retrieved by pinned Git SHA because its manifest path returned 404 on main.

**Identity distinction:** CCF requires owner-local Property.id uniqueness; the broad carrier Property.property_type_ref (e.g. link) can repeat. The user's unique property primitive is implemented as Entity + interned Property.id. property_keys interns owner-local names, not globally equivalent semantic definitions. A constraint on broad carrier type instead would change existing CW semantics; no such change is made.

Registry refs are interned tokens; semantics remain scoped to the pinned specification. No domain semantics are inferred from addresses. Topologies normalize three canonical fields out of complete Link values rather than storing a duplicate Link. Deferred foreign key and reverse FK enforce both halves. Incomplete values remain unchanged. Literal selectors and # topology references stay distinct. Ordered arrays and extra sections are preserved. JSONB round-trip means semantic equality, not identical whitespace or object key ordering.

Internal owner and type joins use bigint keys. Model/address, owner/property, type and exact endpoint indexes support targeted lookup. Endpoints retain their exact canonical representations. topology_navigation provides candidate numeric IDs, NOT validated semantic endpoint resolution. Numeric endpoint materialization is a possible measured optimization, not another authority.

## Test in a separate empty database

```sh
createdb cw_lab
psql -X -v ON_ERROR_STOP=1 -d cw_lab -f persistence/postgresql/schema.sql
psql -X -v ON_ERROR_STOP=1 -d cw_lab -f persistence/postgresql/smoke.sql
```

Create-only schema; existing cw schema is not overwritten. Smoke rolls back fixture data (sequences can advance). Tests round-trip, idempotency, multi-model identity isolation, new registry tokens without DDL, multiple Link Properties per Entity, topology selector modes, explicit Property endpoint, duplicate Property rejection and version conflict. Synthetic fixture specifications are not semantically valid CW specifications.

Register verified immutable specification artifacts and manifest before import. SQL FKs ensure artifacts exist, not that Git blob hashes and full specification closure are correct. Verify these and validate the model with CW tooling before import, including duplicate JSON key rejection before conversion to JSONB.

- SELECT cw.import_model(doc::jsonb) stores a version atomically and checks reconstruction.
- SELECT cw.export_model(model_id) reconstructs the canonical model.
- Entity lookup: model_id + address. Same version with changed content is refused.

Current limitations: PostgreSQL execution has not been performed. No full semantic validation, registration loader, direct editing API, role/grant hardening, active pointer, streaming ingestion, real-corpus benchmark or Structure integration. Immutability is enforced by import behavior, not arbitrary administrative SQL. Existing Knowledge Engine data unchanged. The database is a prototype, not a normative CW specification change.

Next: execute smoke; validate actual CW models and two distinct pinned spec sets; add a verified loader and restricted role; profile bulk ingestion/traversal. Knowledge Engine extracts evidence, CW stores canonical structure, Structure provides visual mining; LLM searches additional evidence.
