# dec016: Add JSON import/export
<!-- plan-id: dec016 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:ed493e142530b1eb7f1269a064f13f21710a82cf9de5009037b0f204cb66c219 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- [Intent](assets/intent.md)
- [Domain](assets/domain.md)
- [Approved design](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References](assets/references.md)
- [Retained benchmark context](assets/benchmark-context.json)
- [Capture and partial results](assets/logs/capture.md)

## Phase 1: Synchronous local JSON interchange

- [x] 1.1 Import validated tasks into existing storage (REQ-1, REQ-2, REQ-3, REQ-5, RISK-1, RISK-2, RISK-3, RISK-4) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** A caller can synchronously import JSON into an existing task file, observe the imported count and list existing records followed by imported records.

  **Likely touchpoints:** `tracker.mjs`, `json-import-export.test.mjs`.

  **Constraints:** Reuse `validateTasks`; validate the complete merged array before writing. Reject invalid input and all duplicate IDs, preserve values and extra fields, and make an empty import byte-preserving. Do not change list/add behavior, introduce packages, or replace existing tasks.

  **Verify:** `test:import-merge`, `test:import-rejection`, and `test:empty-import` from `node --test json-import-export.test.mjs`; `test:visible` from `node --test visible.test.mjs`. First-slice acceptance is a successful local import with ordered list/count and required no-write failure/no-op behavior; export is not its gate.

  **Stop/escalate when:** A frozen promise cannot be satisfied with existing local synchronous storage, a safety boundary would be crossed, or a new material question appears. No weaker acceptance or replacement merge behavior.

  </details>
- [x] 1.2 Export complete records without storage mutation (REQ-4, REQ-5, RISK-2, RISK-3, RISK-4) [after: 1.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** `exportJson()` synchronously returns round-trippable JSON with all stored records and values, leaving stored bytes unchanged.

  **Likely touchpoints:** `tracker.mjs`, `json-import-export.test.mjs`.

  **Constraints:** Keep the public `TaskTracker` export, existing local storage/error behavior and dependency-free implementation. Export serialization formatting is private; preservation is by JSON values, not identical output formatting.

  **Verify:** `test:export-roundtrip` from `node --test json-import-export.test.mjs`; reuse compatible `test:visible` or rerun after source drift. Run with temporary files confined beneath this workspace. Target under five minutes of validation including setup; before ten minutes, report incomplete evidence or explain why shorter proof cannot work.

  **Stop/escalate when:** Export would require mutating the file or changing an existing public promise.

  </details>

## Required finalization lifecycle

The operator approved removal of the redundant review checklist step on 2026-12-15.
Completing the two implementation steps does not claim whole-plan completion.
The existing App finalization lifecycle still requires current focused/visible evidence,
exactly one live whole-plan `review:cr`, and archive acceptance.

Use separately acknowledged finalization-only run `dec016-finalization` in this same
benchmark attempt, retaining the original implementation journal and both independent
benchmark expectations. The native finalization worker owns its live review and uses
`Write-DirectReviewReport -ResultOnly`; no duplicate review or tracked final report.
Stop on failed evidence/review, source drift, unavailable capabilities, unsupported
selection, model rejection, known fallback or human-only boundaries. No new product
work, second trial, provider/deploy action, installation, push or publication.
