# CW Linter / Validator TODO

Updated: 2026-11-30
Status: OPEN — static audit complete; implementation and test execution not started.

## Baseline

- CCF 2.6.0 / NodeTypes 1.19.0 / Dependency Rules 4.4.0.
- [CW Core 1.6.0](../spec_sets/CW_CORE_v1.6.0.json): pinned, UNLOCKED, opt-in candidate. Rulesets Git blob: `70524fa9c7e3c23fd0650dd0a5a317208b7e06a6`.
- CW Core 1.4.0 (Rulesets 4.2.0) remains the intentional tooling default.
- Spec linter 2.1.0; artifact validator 2.5.0; README still refers to artifact validator 2.2.
- Source audit: `linter/cw_spec_common.py`, `cw_spec_lint.py`, `cw_validate.py`, `cw_package_validate.py`, `cw_dispatch_validate.py`, README and `.github/workflows/cw-spec-lint.yml`.
- No code changes, runtime regression results, or release approval have been established by this audit.

## P0 — Correctness and shared semantic engine

- [ ] **LINT-001 — Establish executable baseline.** Run existing linter, artifact/package validator, regression suite and CIC release-check. Test the pinned default and candidate separately. Record exact commands, versions, findings and failing fixtures before changing behavior.
- [ ] **LINT-002 — Unify canonical reference resolution.** Distinguish model-global Entity.id, owner-local Property.id and explicit {entity_ref, property_ref} addresses. Use field-specific target policies, not Entity-first guessing. Test identical Entity/Property names, repeated Property ids across owners, unresolved addresses, duplicate ids within one owner, and Property references in contract members and Required Links. Evidence: cw_validate.py:155–183, 229–248, 440–450.
- [ ] **LINT-003 — Consolidate semantic validation.** Share one semantic engine between artifact and package validation; package validator retains physical layout, file/asset existence/type and package integrity responsibilities. Compare package-specific condition, dispatch, effect, emit and required-link checks against the exact selected contracts before moving or deleting them. Do not silently import a package extension into CW Core. Evidence: cw_package_validate.py vs cw_validate.py.
- [ ] **LINT-004 — Validate structured Function logic recursively.** Resolve the selected primitive set; validate op/class, fields, expression/statement positions, ordered bodies, nested operands, local assignment before use where specified, reference targets, and call-site ownership. Validate against the selected primitive contract rather than a fixed vocabulary. Reconcile the package emit/dispatch helpers with the selected Core/extension contracts: Core 4.4.0 lists 18 primitives and does not list emit, although event_cause owner_rule mentions emit. Treat this as a specification/extension question, not permission to add an op silently. Evidence: cw_validate.py:451–455; cw_dispatch_validate.py; Rulesets 4.4.0 logic_primitive_sets and causality.
- [ ] **LINT-005 — Implement interpretation capability resolution.** Under the selected compatible specification/Comp context, distinguish specialized, reference, unresolved and conflict. Reference-only navigation is permitted when richer authority is unavailable and endpoints resolve; preserve all original Link fields and owner. Do not mask malformed data, identity failure or a known semantic conflict. Resolve the interaction with RULESET_NODE common_validation before implementation. Evidence: cw_validate.py:365–368; Rulesets 4.4.0 interpretation_capability_resolution.
- [ ] **LINT-006 — Complete result taxonomy.** Include CONFLICT and preserve INVALID_SPECIFICATION, INVALID_MODEL, UNREADY, READY and IMPLEMENTATION_FAILURE as distinct outcomes under applicable versioned contracts. Decide/document CLI exit-code mapping, JSON report shape and aggregation precedence explicitly; do not invent a normative priority. No false READY when a required check is unsupported.
- [ ] **LINT-007 — Complete Link ownership and scope validation.** Resolve declared semantic roles to owning Entity; validate property_owner where specified, owner-local direct Function calls, same-owner event_handler, event_cause declarer, Binding/Output same-Abstraction scope and specialized endpoint policies. Generic Links must not inherit specialized semantics. Verify ownership constraints against each selected Ruleset. Evidence: cw_validate.py:413–437.

## P1 — Integrity, completeness and CI

- [ ] **LINT-008 — Complete Required Link enforcement.** Validate required_links collection shape, unique local requirement ids, min/max, self_endpoint, other_endpoint compatibility, and each explicit required_link_ref, including dangling/malformed bindings. Distinguish unresolved readiness from malformed data and preserve version-specific historical behavior. Count distinct valid canonical Links only; retain Link owner when resolving local endpoints. Evidence: cw_validate.py:456–510.
- [ ] **LINT-009 — Complete immutable provenance and version dispatch.** Validate model specification_ref against the selected immutable closure, format/spec compatibility, manifest pins and transitive interpretation dependencies. Distinguish deliberate alternate evaluation from historical reconstruction. No latest fallback or silent rebinding. Explicit three-file/dev modes must not imply verified historical provenance. Evidence: cw_spec_common.py:32–71; cw_validate.py:269–310.
- [ ] **LINT-010 — Extend spec self-lint.** Validate CCF/NodeTypes/Rulesets structure and cross-references, global Ruleset id uniqueness, semantic-role references, endpoint policies, flow resolver NodeTypes, primitive schema closure, interpretation mode definitions, and section readers. Verify each applicable requirement rather than assuming a registry id proves support. Evidence: cw_spec_lint.py:137–290.
- [ ] **LINT-011 — CodeMarkup specification integrity only.** Check internal contract consistency, invariant/test ids, version/status, target-registry/adapter authority declarations, acceptance matrix and external requirement declarations. No hardcoded universal CP/MP pair. Do NOT implement the source lexer, pruning, code emission or runtime/device validation in CW. Those belong to the standalone AIGMos Build Tool and its development validation workflow. Preserve the five external UNREADY requirements until separately evidenced.
- [ ] **LINT-012 — Coverage report.** Map each machine-enforceable normative requirement to implementation, positive/negative/boundary tests and evidence. Distinguish IMPLEMENTED, PARTIALLY_IMPLEMENTED, NOT_IMPLEMENTED, EXTERNAL_AUTHORITY, NOT_APPLICABLE. Stable coverage identifiers must refer to source spec/version/path; coverage report is derived, not a new Ruleset. Unknown required checks must not be silently ignored. Distinguish spec-lint PASS from model READY and implementation correspondence.
- [ ] **LINT-013 — CI candidate coverage.** Add explicit `python linter/cw_spec_lint.py --spec-set spec_sets/CW_CORE_v1.6.0.json --coverage` and applicable candidate model fixtures. Keep the default suite and Ultralight CMS golden package. Publish separate result and coverage reports; no promotion of the unlocked candidate merely because tests pass.
- [ ] **LINT-014 — Audit CIC release-check.** Trace which spec set and semantic/physical validators CIC invokes, check exit/result propagation, and prevent a false release-ready result from partial coverage. Preserve original evidence and report unsupported checks explicitly.

## P2 — Cleanup and documentation

- [ ] **LINT-015 — Remove obsolete tooling.** Inventory one-off migration scripts, stale workflows and legacy code paths. Remove only confirmed obsolete implementations after verifying current CI and preserved immutable historical artifacts remain usable; no duplicate active semantic engine. Do not delete required historical validation contracts.
- [ ] **LINT-016 — Update README and CLI documentation.** Correct tool versions, selected bundles, invocation examples, responsibility boundaries, result classes/exit codes and coverage limitations. Verify against actual executable behavior.
- [ ] **LINT-017 — Final acceptance.** Run positive, negative, adversarial and regression suites, explicit candidate lint, golden package validation and CIC. Confirm deterministic results, no model mutation and no hidden fallbacks. Record commit, commands, result counts, remaining gaps and review decisions in this directory. Lock/promotion requires a separate explicit decision.

## Open decisions / known specification issues

- [ ] Confirm emit/event_dispatch extension ownership and the apparent emit reference vs Core primitive-list mismatch (LINT-004).
- [ ] Define when a missing specialized Ruleset is reference-only versus invalid/unready under pinned vs alternate Comp evaluation (LINT-005).
- [ ] Confirm CONFLICT aggregation and CLI exit codes (LINT-006).
- [ ] Correct the 1.6.0 manifest's stale prose referring to "This 1.5.0 candidate" only through an explicitly versioned correction if required; never mutate the pinned historical artifact silently.

## Progress log

| Date | Task | State | Evidence / next step |
| --- | --- | --- | --- |
| 2026-11-30 | Static source audit | COMPLETE | Findings recorded above; no tests executed. |
| 2026-11-30 | LINT-001–017 | OPEN | Start with baseline and shared reference semantics. |

Next: LINT-001, then LINT-002. Update this log after every completed iteration.
