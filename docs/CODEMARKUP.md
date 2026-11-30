# CW CodeMarkup: metadata-only comments and target-agnostic composition

**Specification:** CW Dependency Rules **v4.4.0** / CodeMarkup **v1.1.0**  
**CW bundle:** `spec_sets/CW_CORE_v1.6.0.json` (development tooling default; candidate remains UNLOCKED).  
**Status:** **UNLOCKED**, normative interpretation specified; standalone AIGMos Build Tool implementation and its development validation are external/pending.

## Core invariant

> **Comments are metadata ONLY. They never execute as comments in the raw source.**

A source comment may carry **a representation of code**. It becomes executable only if the selected, versioned language adapter explicitly materializes that payload into a **new derived output artifact**. CodeMarkup markers do not create canonical identities, authoritative dependency graphs or readiness evidence by themselves.

CW Core places **no universal limit on targets**. CPython (`CP`) and MicroPython (`MP`) form **one example target pair**, not reserved CodeMarkup keywords, not the complete target set and not mandatory for other languages or deployments. A build may select any registered target, including a composite hardware/runtime/OS/deployment target. Registration and compatibility come from a pinned target contract, never from naming guesses.

## Authority and independent module boundary

| Component | Responsibility |
| --- | --- |
| CW CCF + NodeTypes | Unchanged canonical structure and available semantic sections |
| CW Dependency Rules | CodeMarkup interpretation, acceptance criteria, provenance requirements |
| Target registry and language adapter | Declare valid target identities, groups, compatibility, comment grammar and materialization |
| **AIGMos Build Tool** | **Independent module**: consumes the source composition and Build Profile, resolves dependencies and emits a new target composition |
| AIGMos development validator/tests | Verify Build Tool implementation against CW CodeMarkup acceptance criteria |
| AIGMos Runtime | Runs generated composition; does not implicitly build it |

The Build Tool may run **inside the source AIGMos composition** and derive a new composition **from that very source**:

```text
running source composition (may include Build Tool)
     + pinned source snapshot / canonical model
     + target registry + adapter
     + Build Profile (selected target + feature/module set)
                           ↓
             standalone Build Tool
                           ↓
             new target composition
```

The original composition **MUST NOT be mutated**. The new composition includes Build Tool only if explicitly selected and compatible. A new composition may be smaller, equivalent or larger **only if** additional source components and their dependencies are actually available. No duplicate Module Registry SSOT is created.

## Target-independent selection

A registered **target ID** is unique and case-sensitive. The target registry explicitly defines its applicability and any group/compatibility relationships; platform IDs, target groups and target descriptions are **not** inferred from names. CW does not constrain target count to two.

Region names use these abstract forms:

```text
# <FEATURE>            # common feature region
# </FEATURE>

# <FEATURE.TARGET>     # a target-specific implementation of that feature
# </FEATURE.TARGET>
```

`TARGET` must resolve against the pinned target registry and the selected source-header contract. A feature is selected once by its base identity, for example `AC`, while `AC.CP`, `AC.MP` or `AC.ESP32` are **variants of that same feature** only if the corresponding targets were explicitly registered. `AC.ESP32` is illustrative, not a universal supported target or a compatibility assertion.

There may be three, ten or more target variants for a feature. For a selected target, the builder retains only explicitly applicable regions, materializes code representation through the registered adapter, and **physically deletes** nonapplicable regions and feature-specific imports/hooks. An unregistered target, ambiguous target group or unproven compatibility is a validation/build failure, never a fallback to CP or MP.

A target may represent a complete deployment configuration rather than only a language interpreter. The selected target's meaning must be supplied by the registry.

## Source header and historical compatibility

The first three Python source-header lines remain, in fixed order:

```python
# deps: ["HC.STATE"]
# libs: []
# target: BOTH
# prune: ["AC"]
```

The optional fourth `# prune` line immediately follows the third line and declares selectable **features**, not direct dependencies or separately selectable target suffixes. `# deps` / `# libs` remain the authoritative **direct-only** source dependency union across the annotated file; conditional direct uses are verified against their source spans and the selected target. A derived target output declares only surviving direct dependencies. Transitive closure is computed, not stored as another SSOT.

**`BOTH` is not a CW universal keyword.** In the above **CP/MP example** it is a target-group selector only if a migrated AIGMos Source Dependency Header contract explicitly defines it. The historical source-header **v0.2.0** instead defines `MP` as MP+CP compatible, `CP` as CP-only, and does **not** permit `BOTH`. Its original meaning is preserved. A new header version must register arbitrary targets/groups and their compatibility explicitly.

For other registered targets the field remains `# target: VALUE` in the Python adapter; `VALUE` is interpreted **only** under the pinned source-header contract. No new reserved universal target name or guessed multi-target syntax is introduced.

## Accepted CP/MP Python example (not a CW limit)

```python
# deps: ["HC.STATE"]
# libs: []
# target: BOTH
# prune: ["AC"]

def execute(command):

    # <AC.CP>
    authorize_cp(command)
    # </AC.CP>

    # <AC.MP>
    # authorize_mp(command)
    # </AC.MP>

    return dispatch(command)
```

Under this **specific Python checkout adapter**, raw Git checkout runs the active CP body; MP code is **inert comment metadata** until explicitly selected and materialized. The example omits definitions/imports for brevity and is not runnable proof.

| Target/profile | Result inside `execute` |
| --- | --- |
| CP + AC | `authorize_cp(command)`; no MP body |
| MP + AC | `authorize_mp(command)`; no CP body |
| CP or MP without AC | Neither AC implementation |
| Any other registered target + AC | The corresponding declared variant, if applicable; otherwise an explicit failure if required code is missing |

For selected MP comment payload, the Python adapter removes **exactly one** `# ` code-comment prefix from each nonblank payload line **inside that selected region only**. A literal `# # note` emits `# note`, still an inert comment. These are Python-adapter rules, **not** universal materialization semantics for all targets.

An example generic feature might have `# <AC.TARGET_A>`, `# <AC.TARGET_B>`, `# <AC.TARGET_C>` in one source. All three identities and the representation of each body must be registered; their number and labels are not hardcoded in CW.

## Strict parsing, validation and provenance

- Source language adapter performs lexical tokenization (Python uses COMMENT tokens, not regex matching inside strings/docstrings). The Python syntax uses one `#` marker, not `##`.
- Comment payloads, markers and header directives are **metadata**. In strict opt-in CodeMarkup, unregistered/free-form comment directives fail. No implicit execution, guessing or commented-code activation exists.
- Python example region tags are exact, case-sensitive, indentation-matched, non-nested and balanced; empty, crossed, undeclared and malformed regions fail.
- Raw-source checkout target and active/metadata body convention are **language-adapter-specific**, not universally `CP`.
- A Build Profile explicitly selects its target ID and included features/modules; it is not a second dependency registry. Selection and pruning must be deterministic for identical pinned source, model, registry, adapter, profile and Ruleset inputs.
- Build Tool validates emitted source using the selected language/target adapter; pruned imports, dangling CS/Event/TER references, incompatible target capabilities or invalid generated syntax are failures. It never inserts invented `pass`, guards or imports to hide failures.
- Provenance includes source/target composition identity, immutable source hashes, pinned source-header/adapter/target registry versions, selected feature and target, region spans, output-line mapping, output hashes and explicit implementation-correspondence findings.
- CW `READY` or CIC import success is **not** CodeMarkup build correctness, runtime compatibility or device test evidence.

Machine-readable acceptance matrix: `CodeMarkup CM-T01`–`CM-T27` in `CanonicalWireframe_Dependency_Rules_v4.4.0.json`. CP/MP tests are **regression examples**; tests CM-T20–T27 prove arbitrary-N target support, registry validation, target-specific checkout conventions and deriving a new composition from the running source.

## Implementation status

**Specification v1.1.0 is UNLOCKED.** AIGMos implements and tests the CodeMarkup parser, target registry, language adapters, dependency resolution, physical pruning, generated composition integrity and target validation within its **standalone Build Tool development**. CW defines the contract and records versioned evidence; it does not implement a duplicate CodeMarkup validator. Existing CW/CIC tools remain unchanged and cannot claim these checks have passed.

**One model. Many topologies. No duplicate truth.**
