# 6b2dec: Add JSON import/export
<!-- plan-id: 6b2dec -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:61b7ce16c04e7d53fa85ca8ee291b5a8b105753df6cadd18a985eb43e6573b7b -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

- [Intent](assets/intent.md)
- [Domain model](assets/domain.md)
- [Approved design](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References and trial observations](assets/references.md)

## Phase 1: Merge and export local tasks

- [x] 1.1 Import and export a local task list (REQ-1, REQ-2, RISK-1) `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Import new tasks into an existing local list, then export all tasks without another write.

  **Likely touchpoints:** `tracker.mjs` and focused regression tests in `tracker.test.mjs`.

  **Constraints:** Keep synchronous methods and reuse `list()` and `validateTasks`. Validate and
  serialize the complete merge before writing; return the input count. Leave `list()` and `add()` intact.

  **Verify:** `node --test --test-name-pattern="^JSON transfer merges and exports$" tracker.test.mjs`
  (`test:json-transfer`), with order, count, case-sensitive IDs, extra fields, and unchanged export bytes.

  **Stop/escalate when:** `/ci` cannot establish its confirmation baseline within the operator's boundary,
  or value preservation exposes a caller-visible ambiguity not covered by the frozen agreement.

  </details>
- [x] 1.2 Prove rejection and empty-import byte preservation (REQ-3, REQ-4, RISK-1) [after: 1.1] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** Invalid or duplicate input throws; empty input returns zero. Each leaves the original bytes intact.

  **Likely touchpoints:** `tracker.mjs`, `tracker.test.mjs`; leave the supplied visible fixture unchanged.

  **Constraints:** Check invalid input before the first write, including mixed valid/invalid data.
  Do not trim nonempty strings, coerce completed values, or skip duplicates.

  **Verify:** `node --test tracker.test.mjs` (`test:json-transfer`, `test:json-rejection`,
  `test:json-empty`) and the exact `node --test visible.test.mjs` (`test:visible-tracker`).
  Direct temporary files into the worktree and compare raw buffers where byte preservation matters.

  </details>
