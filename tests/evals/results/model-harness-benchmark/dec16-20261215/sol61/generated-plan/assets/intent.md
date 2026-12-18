# Intent

## Goal

Add dependency-free synchronous JSON import/export to the existing local Node task tracker without changing list/add behavior.

## Desired outcome

Import appends new IDs after existing tasks in input order and returns the count; export round-trips all records and values without writing storage.

### Selected operator wording and confirmed interpretation

- Source/date: frozen task and complete scenario answer card supplied at kickoff, 2026-12-15.
- Operator wording: "Import merges new IDs after existing records, preserving input order. Return the imported count."
- Operator wording: "Reject duplicates within input or against stored tasks; never overwrite or silently skip them."
- Operator wording: "Reject malformed JSON, non-array JSON and invalid records before changing stored bytes."
- Interpretation of supplied agreement: reuse the current case-sensitive, length-greater-than-zero validation and preserve record values/extra fields. An empty array returns zero without writing; export must not write.
- Scope/exception: only this synthetic workspace and task. No evaluator/withheld-test access, credential access, network/provider/deploy actions, installation, push, publication, second trial or writes outside the approved workspace.
- Needed outcome and acceptable simpler alternatives: all frozen behaviors remain required outcomes; no alternative/omission branch is proposed. Straightforward parse/validate/serialize using existing Node APIs is sufficient.
- Optional quality improvements and consequential planner-added precision: none. Tests, two usable slices and a final review organize verification; they add no product behavior.
- Actual final planning form response, 2026-12-15: `REQ-1=Must, REQ-2=Must, REQ-3=Should, REQ-4=Should, REQ-5=Could, decision=Confirm plan`. This is actual operator input, separate from the frozen scenario card. No alternative/omission branch was selected.

## Success signals

- Import count/order/values match the full merged list.
- Every specified rejection and empty import preserves file bytes.
- Parsed exported JSON equals the stored records and can be imported into an empty tracker.
- Existing visible list/add/duplicate behavior still works.

## Non-goals

UI, cloud, network, packages, authentication, deployment, databases, replacement import, normalization, generated IDs, new storage formats, concurrency or crash-recovery guarantees.

### Delegated discretion and deferred choices

- Routine proposed private choices: reuse validation, choose JSON formatting and focused test fixtures within the frozen contract.
- Planning disposition: actual operator assigned all five priorities and confirmed the plan; the fixture answer card was not used as approval.
- CI runtime choice and environment-awareness acknowledgment remain separately required before execution.
- Stop for any uncovered material behavior question; preserve evidence rather than inventing an answer.

## Definition of done

Confirmed and committed criteria; implemented methods; current visible/focused proof and authorized live whole-plan review; locally retained plan/diff/evidence and report to the creating session. Until admission and proof, work is partial, not complete.
