# CW CodeMarkup: source metadata and target/feature pruning

**Specification:** CW Dependency Rules v4.3.0 / CodeMarkup v1.0.0  
**Status:** UNLOCKED, specified but not implemented/validated by the current CW/CIC mapper.  
**CW Core bundle:** `spec_sets/CW_CORE_v1.5.0.json` (explicit opt-in; existing tool default remains v1.4.0).

## Non-negotiable invariant

> **Comments are metadata ONLY. Never executable code in the raw source.**

An unbuilt Python file interprets all `#` comment tokens as inert metadata. CodeMarkup allows metadata to *carry a representation of source code*, but this is **not executable in the original checkout**. Only a versioned, explicit, validated build transformation can materialize a selected MP payload into executable Python in a **new derived artifact**.

No extra CCF primitive, NodeType, architectural layer, Module Registry SSOT, or AIGMos Hardcore mechanism is introduced. The selected canonical model remains authoritative; source-code comments are implementation evidence interpreted through a pinned mapper contract.

## Headers and target scope

The first three source lines, in exact order, are:

~~~python
# deps: ["HC.STATE"]
# libs: []
# target: BOTH
# prune: ["AC"]
~~~

The fourth `# prune` line is optional; when present it must immediately follow the three mandatory lines. All four directives use **one `#` marker**, not `##`. IDs are case-sensitive. `# prune` declares logical selectable features, **not** dependencies and **not** independent variants named `AC.CP`/`AC.MP`.

**Compatibility warning:** AIGMos Source Dependency Header **v0.2.0** defines `MP` as compatible with both MP and CP, `CP` as CP-only, and does **not** permit `BOTH`. The example above requires an **explicit migrated header contract**, not implicit reinterpretation of v0.2.0. Under that future contract, `CP` = CP-only, `MP` = MP-only, and `BOTH` = both targets. Historical v0.2.0 retains its original interpretation.

## Canonical accepted source pattern

~~~python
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
~~~

The original checkout is parseable on CPython: `authorize_cp(command)` is ordinary active source and `# authorize_mp(command)` is an **inert metadata payload**. CP runtime execution still requires referenced functions to exist. Raw checkout is **not** a Build Profile and does not claim that AC is omitted.

These source-marker forms are valid in the Python adapter:

| Region | Raw checkout | CP build, feature selected | MP build, feature selected | Feature not selected |
| --- | --- | --- | --- | --- |
| `# <AC>` … `# </AC>` | Common body active | Keep body | Keep body | Remove body |
| `# <AC.CP>` … `# </AC.CP>` | CP body active | Keep body | Remove body | Remove body |
| `# <AC.MP>` … `# </AC.MP>` | MP body commented | Remove body | Remove one code-comment prefix per nonblank payload line | Remove body |

A feature can be selected once, e.g. `AC`; `AC.CP` and `AC.MP` are inherited target variants. Non-nested adjacent regions are allowed. Nested, crossed, unbalanced, duplicated, empty or undeclared regions fail. Valid feature tokens are `[A-Z][A-Z0-9_]*`, with at most one target suffix `.CP` or `.MP`. Tags use the exact `# <ID>`/`# </ID>` syntax (or suffixed equivalent), with matching indentation and case.

## Generated examples

CP + AC:

~~~python
# deps: ["HC.STATE"]
# libs: []
# target: CP

def execute(command):
    authorize_cp(command)
    return dispatch(command)
~~~

MP + AC:

~~~python
# deps: ["HC.STATE"]
# libs: []
# target: MP

def execute(command):
    authorize_mp(command)
    return dispatch(command)
~~~

MP without AC:

~~~python
# deps: ["HC.STATE"]
# libs: []
# target: MP

def execute(command):
    return dispatch(command)
~~~

These are expected *illustrative outputs*, not assertions that the current CW/AIGMos Build Tool can emit them. The emitted header must be derived from the surviving direct references, not copied blindly from the full union of source dependencies.

## Strict interpretation, no hidden comments

- For files opting into this CodeMarkup grammar, all Python **COMMENT tokens** are metadata; directives, region markers, and MP payloads are the declared forms. Unregistered free-form/inline comments fail strict validation.
- The lexer must distinguish actual comments from strings/docstrings containing `# <AC>`; regex-only source scanning is insufficient.
- MP payload lines carry exactly one removable `# ` prefix after original indentation. The builder removes it **only inside a selected MP region**. Literal comment payload `# # note` emits `# note`, still a comment.
- The builder never autogenerates `pass`, import statements, runtime guards or inferred code repairs. If pruning breaks a Python suite or dependency closure, the build fails.
- All omitted feature/target code, exclusive imports and exclusive hooks are physically absent from emitted artifacts. Pruning does not authorize access at runtime.

## Dependency and provenance contract

`# deps` and `# libs` are the authoritative **direct-only** code dependency declarations for the source file, with the union of references used across common/annotated variants. `# prune` is a feature selector declaration, **not** another dependency list. A source mapper assigns actual imports and direct uses to explicit source spans/feature conditions and verifies them against the header and canonical dependency constraints. The Build Tool derives transitive closure; it never stores another competing `requires` truth. A generated target header contains only its surviving direct dependencies.

Mapper evidence must preserve file canonical identity, source content hash, pinned source-header contract, region ID/span, canonical feature identity, selected target/profile, source-to-output locations, output hash, and explicit model-to-implementation findings. CodeMarkup presence alone cannot establish canonical READY, implementation correspondence, Python target compatibility or device behavior.

The Ruleset's machine-readable `code_markup.acceptance_matrix` contains `CM-T01` through `CM-T19`, including historical header behavior, mismatched annotations, imports and deterministic output.

## Implementation boundary and current state

The CW Core v1.5.0 opt-in bundle pins CCF 2.6.0 + NodeTypes 1.19.0 + Rulesets 4.3.0. **It is UNLOCKED**: the current `cw_spec_lint.py` and `cw_validate.py` have not implemented CodeMarkup grammar/transform/verification tests. Run their current general checks only as general CW checks, never as proof of CodeMarkup acceptance. CIC still treats sources as opaque Assets and extracts implementation evidence without source-region pruning.

Open integration work: migrated AIGMos header contract; executable Python lexer/mapper/transform/target validation; explicit feature/target conditional direct-dependency checking; AIGMos policy on Hardcore in-file pruning versus whole-module selection above that boundary; target runtime/device evidence. No historical CCF/NodeTypes/Ruleset or source-header artifact is rewritten retroactively.

**One model. Many topologies. No duplicate truth.**

