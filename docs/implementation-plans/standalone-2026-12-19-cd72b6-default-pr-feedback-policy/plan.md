# cd72b6: Default PR feedback policy
<!-- plan-id: cd72b6 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:9a7adcec080da467781ca86c86fdef37f027ff3d0d99e35d99189b845fe2ba5a -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Design — [assets/design.md](assets/design.md)
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md)
- References — [assets/references.md](assets/references.md)

## Phase 1: Select and respond to current feedback
<!-- worktree: (recorded by /ci when worktree is created) -->

- [ ] 1.1 Process eligible review feedback through the existing interactive skill (REQ-1, REQ-2, RISK-1, RISK-2, RISK-3) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** In a mocked PR with mixed feedback, the default route proposes action for a selected
  current review item, then previews a `GHC: ` reply and retains the existing release gates.

  **Likely touchpoints:** The `process-pr-comments` skill and `GitHubPr.psm1`, the focused Pester
  fixtures in `tests/pprc/GitHubPr.Tests.ps1`, and the existing skill design note.

  **Constraints:** Reuse the review snapshot, host choice protocol, authenticated GitHub path,
  and deduplication. Do not depend on factory state or change factory code. Mock all PR effects.

  **Verify:** `test:Pprc.DefaultFeedbackSelection` and `test:PersonalFactory.InteractiveReview`,
  using focused Pester cases for deterministic behavior and the skill's approval instructions.

  **Stop/escalate when:** Selection cannot be tied to the active PR and exact review revision, or
  the visible reply could change after release approval beyond the displayed SHA substitution.

  </details>
