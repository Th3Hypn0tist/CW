# CW Linters and Validators

CW has two separate validation tools:

```text
cw_spec_lint.py
    Is the selected specification set internally coherent?

cw_validate.py
    Does this CW canonical artifact conform to the selected specification set?
```

Both tools are local-first and use only the Python standard library.

The key boundary is:

> **Importers produce CW only. NodeTypes and Rulesets are selected after import.**

The validator does not contain a fixed code, UML, business, or other domain vocabulary. A compatible NodeTypes/Rulesets pair can be added or replaced without changing the CW import format or the validator implementation.

## Specification sets

A specification set binds exactly these roles:

```text
CCF
NodeTypes
Rulesets
```

The current tooling default is pinned by:

```text
spec_sets/CW_CORE_v1.6.0.json
```

Current default bundle:

```text
CCF        2.6.0
NodeTypes  1.19.0
Rulesets   4.4.0
```

CW Core v1.6.0 is the development tooling default. Its CodeMarkup candidate remains **UNLOCKED**; default selection is not a lock or an implementation acceptance decision. Existing immutable manifests and the historical 1.4.0 default declaration remain preserved.

The manifest may pin each file with its Git blob SHA. If a pinned root artifact has been moved to `History/`, the resolver accepts the archived file only if its Git blob SHA exactly matches the manifest. Missing pins or mismatching content fail; no newer version is substituted. Existing manifests remain byte-for-byte unchanged. A present file with a wrong hash is rejected even if an archived copy exists.

### Default

```bash
python linter/cw_spec_lint.py --coverage
python linter/cw_validate.py artifact.json
```

Both commands search upward from the tool location for `spec_sets/CW_CORE_v1.6.0.json`. A repository with a `spec_sets/` directory but without the pinned default fails rather than implicitly selecting the newest root artifacts. To select the current development bundle explicitly:

```bash
python linter/cw_spec_lint.py --spec-set spec_sets/CW_CORE_v1.6.0.json --coverage
```

CI checks the pinned 1.6.0 development default and the historical 1.4.0 and 1.5.0 manifests, independently of external Build Tool acceptance. JSON lint output identifies the selected versions and manifest status.

### Explicit specification-set manifest

```bash
python linter/cw_spec_lint.py --spec-set /path/to/UML_SPEC_SET.json --coverage
python linter/cw_validate.py artifact.json --spec-set /path/to/UML_SPEC_SET.json
```

### Explicit three-file selection

```bash
python linter/cw_spec_lint.py \
  --ccf Canonical_Contract_Format.json \
  --nodetypes UML_NodeTypes.json \
  --rulesets UML_Rulesets.json

python linter/cw_validate.py artifact.json \
  --ccf Canonical_Contract_Format.json \
  --nodetypes UML_NodeTypes.json \
  --rulesets UML_Rulesets.json
```

### Legacy directory selection

A directory containing exactly one CCF, one NodeTypes artifact and one Rulesets artifact is still supported:

```bash
python linter/cw_spec_lint.py --dir /path/to/specs
python linter/cw_validate.py artifact.json --spec-dir /path/to/specs
```

Directory discovery is compatibility behavior, not semantic authority. Ambiguous directories fail rather than using a latest-version rule.

## CodeMarkup verification boundary

CW Rulesets 4.4.0 / CodeMarkup 1.1.0 specifies source comments as **metadata ONLY** and target-independent region selection. CP/MP is one Python adapter example; arbitrary registered targets are valid. The Ruleset is **UNLOCKED** and is selected by the development default.

`cw_spec_lint.py` and `cw_validate.py` do **not** currently parse or validate Python CodeMarkup comment tokens, perform pruning, prove surviving target imports, or verify model-to-implementation correspondence. A general lint PASS for an explicitly selected v1.6.0 manifest is **not a CodeMarkup acceptance result**. The standalone AIGMos Build Tool and its development validator/tests implement and verify CodeMarkup behavior; CW's general model validator is not a substitute. Do not claim READY/LOCKED on that basis.

See [CodeMarkup contract](../docs/CODEMARKUP.md) for the exact accepted grammar, historical header-version boundary and acceptance matrix.

## `RULESET_NODE`

`RULESET_NODE` governs the Node root itself.

```text
NodeType
    defines what semantic sections the Node has available to present

RULESET_NODE.section_readers
    defines how those sections are read from canonical CW data
```

The linter checks this contract generically. It does not hardcode the concrete section vocabulary.

For CW Core 1.1:

```text
code     -> inherited links + functions + events + required_links + data + effects + representation
abs      -> inherited links
DOC      -> inherited links + representation
contract -> inherited links + members
```

`contract.members` is an Entity-root field interpreted by `RULESET_NODE`. It declares explicit normative Contract scope. Implementation-side Contract affiliation is a separate Link claim.

## Links

Links are the universal relational navigation mechanism.

The selected Rulesets may provide one open generic Link Ruleset. With that rule selected by `Property.ruleset_ref`, an explicit relation selector can be read and preserved without requiring a dedicated Ruleset for every possible relation label.

CW Core 1.1 distinguishes two generic Link selector forms:

```text
#ABS:Runtime
```

A leading `#` means the selector is a canonical topology identity reference. The referenced topology Entity must resolve, and `parent_ref -> child_ref` expresses hierarchy only inside that topology.

```text
ABS:Runtime:dependency
```

Without a leading `#`, the selector is an open literal relation name. It is preserved exactly and no canonical identity is inferred from its prefix.

Topology hierarchy does not imply dependency, causality, ownership, authority, containment or implementation semantics. Those remain independent specialized Links when required.

The same canonical Node may participate in multiple overlapping topology hierarchies without duplication.

Specialized Link Rulesets remain valid when additional semantics are required, for example Event causality, Function calls or implementation-side Contract affiliation.

`contract_affiliation` is directed:

```text
#LOGIC implementation -> #CTRCT contract
```

It states that an implementation FILE affiliates itself with the Contract as a whole. It does not silently add that FILE to `CTRCT.members`.

This distinction is intentional:

```text
CTRCT.members        = declared normative Contract scope
contract_affiliation = implementation-side affiliation
```

Both claims can be queried independently without duplicate truth.

This means:

```text
StructureTree = hierarchical navigation
Links         = relational navigation + explicit topology hierarchy
```

Both navigate the same canonical identities.

## UML or another domain

A UML specification is not a different import format. A producer still emits CW canonical data.

A UML test therefore becomes:

```text
source
  -> importer
  -> CW canonical model
  -> UML specification set
  -> cw_spec_lint / cw_validate
```

A UML NodeTypes registry may declare UML NodeTypes and available sections, while its Rulesets define how those sections are read. The same validation executable is used unchanged.

## Specification-linter result

```text
0  PASS
1  specification integrity failure
2  operational failure
```

`--json` emits machine-readable output. `--coverage` reports the generic validation surface and confirms that concrete NodeType/domain Link vocabularies are not hardcoded.

## Artifact-validator results

```text
INVALID_SPECIFICATION
INVALID_MODEL
UNREADY
READY
IMPLEMENTATION_FAILURE
```

CLI exit codes:

```text
0  READY or UNREADY
1  INVALID_MODEL or INVALID_SPECIFICATION
2  IMPLEMENTATION_FAILURE
```

`UNREADY != INVALID_MODEL`.

The validator first self-lints the selected specification set unless `--skip-spec-lint` is supplied for isolated debugging.

CW artifact validator additionally validates:

- `contract.members` is an array of unique canonical refs.
- unresolved member refs remain `UNREADY` rather than being guessed.
- a generic `RULESET_LINK` selector beginning with `#` resolves a canonical topology Entity.
- a resolved topology selector must be compatible with the `topology_entity` NodeType family.
- literal relation selectors without `#` are not identity-resolved.

## Canonical boundaries

The tools do not infer semantics from filenames, paths, directory placement, renderer geometry, colors, names, source-code proximity, or a “latest” registry.

The authority chain is:

```text
CW canonical data
  + explicitly selected specification set
    -> NodeTypes: what exists to present
    -> Rulesets: how it is read
  -> derived StructureTree / Links / renderer projections
```

No projection becomes a second source of truth.
