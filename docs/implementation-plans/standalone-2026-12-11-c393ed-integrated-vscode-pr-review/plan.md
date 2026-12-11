# c393ed: Integrated VS Code PR review
<!-- plan-id: c393ed -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:db8735f54b8dd0d9e1c9f8a954967ac20f02125880f2b47087f6c637f7352dcf -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->

## Assets

- [Intent](assets/intent.md), [domain](assets/domain.md), [design](assets/design.md)
- [Requirements](assets/requirements.md), [risks](assets/risks.md), [decisions](assets/decisions.md)
- [References](assets/references.md)

## Phase 1: GitHub in-editor review

- [x] 1.1 Prepare and explain the provider-aware GitHub review handoff (REQ-1, REQ-2, REQ-3, RISK-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** The smallest usable slice is a human opening one accessible, same-repository GitHub PR in the isolated Windows desktop VS Code window, selecting it via the official extension, and reaching its changed files and an inline comment editor. The helper supplies the exact selection, pinned delta, and a distinct fallback; the operator observes actual Review Mode in 1.2.

  **Likely touchpoints:** `scripts/skalary/{Prepare-ReviewPr.ps1,ReviewPr.psm1}`, installed skill payload and marketplace generation, `tests/skalary/ReviewPr*.Tests.ps1`, review-pr design note.

  **Constraints:** Explain the documented human Checkout path and DEC-3 preconditions before recommending Checkout. Keep exact-Git evidence independent of extension state. Preserve provider validation and Azure fallback. No automatic setup, extension commands or provider writes. If branch changes are proved necessary, constrain them per DEC-3 without weakening isolation.

  **Verify:** `test:ReviewPr.InEditorHandoff` (add focused selector in `ReviewPrNative.Tests.ps1`), `test:ReviewPr.ExactLocalComparison`, `test:ReviewPr.ProviderHandoff`; use installed payload via the native launch harness. Names match `*test:ReviewPr.InEditorHandoff*`, `*test:ReviewPr.ExactLocalComparison*`, `*test:ReviewPr.ProviderHandoff*`; exercise changed checkout behavior in the existing hook/filter and refusal cases if needed. These checks do not prove desktop attachment.

  **Stop/escalate when:** The documented route cannot preserve the pinned review identity or caller isolation, or requires undocumented activation, shared configuration, or automatic credential/trust changes.

  </details>

- [ ] 1.2 Qualify GitHub Review Mode on a real PR (REQ-1, REQ-2, RISK-1, RISK-3) [after: 1.1] @human `M`
  <details><summary>Details</summary>

  **Steps:**
  1. Choose one open, accessible same-repository test PR on GitHub and an authorized Windows VS Code profile with the official extension enabled. Prepare it using the updated installed skill from an isolated caller.
  2. Before Checkout, use the installed version and worktree configuration to establish its expected effects on shared refs/config and hooks/filters. If effects are unknown or exceed DEC-3, do not try it against caller-shared state; record the blocker and keep the fallback. Otherwise select the PR and use the documented Checkout. Compare repo/PR and local HEAD to the pinned identity; open a changed file and its inline comment editor. Observe review submission controls without submitting.
  3. Record profile and extension version, PR identity, head, controls observed, and caller invariants. Also check the handoff in an existing profile without the extension if available, or record the unavailable case as fixture-only.

  **Verify:** `file:docs/design-notes/architecture/review-pr.design.md#contains:GitHub desktop qualification` locates the qualification record; human observations, not the marker, prove exact attachment, comment editor, visible controls and caller isolation. A missing profile, denied access, different HEAD, unsupported worktree, or missing controls leaves this step open.

  **Rollback:** Discard any typed text, exit Review Mode, and close the isolated window. Retain the folder or remove it later through normal Git worktree cleanup after verifying no user changes. No provider change to undo.

  </details>
