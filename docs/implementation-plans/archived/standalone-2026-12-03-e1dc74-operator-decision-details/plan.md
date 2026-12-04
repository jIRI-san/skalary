# e1dc74: Explain consequential choices without approving them
<!-- plan-id: e1dc74 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:64e8b641f6b2a9730cca0f9ae6d324c6b5370f370134df3c79223a7b0059b391 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- [Intent](assets/intent.md) · [Domain](assets/domain.md) · [Interaction and examples](assets/design.md)
- [Requirements](assets/requirements.md) · [Risks](assets/risks.md) · [Decisions and pilot limits](assets/decisions.md) · [References](assets/references.md)

## Phase 1: Explain a choice without taking it

- [x] 1.1 Demonstrate a pending planning choice, explanation and unchanged re-offer (REQ-1, REQ-2, RISK-1) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** In a local, non-mutating planning example, the operator can tell what each option does to the goal before choosing, ask for more detail twice, and still face the original decision.

  **Likely touchpoints:** The source CIP decision protocol (also shipped to CEP), its worked question, and the focused question cases in `tests/skalary/InstructionLanguage.Tests.ps1` or `PlanIntent.Tests.ps1`.

  **Constraints:** Use the existing Markdown brief and host input. No side effect from an explanation; the demonstration uses an illustrative decision, not a real confirmation or remote write.

  **Verify:** Exercise the worked example in `assets/design.md` with the changed instructions. Show the initial brief, details response and re-offered labels/order, including what remains unauthorized; distinguish observed behavior from text-contract checks. Run the new focused cases.

  **Stop/escalate when:** A requested outcome would change protected criteria rather than explain an existing option. Preserve the pending decision and reopen only the affected criteria.

  </details>
- [x] 1.2 Carry the same choice across existing decision surfaces without prompting delegated work (REQ-1, REQ-2, REQ-3, RISK-1, RISK-2) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The consequential-choice rule travels with the applicable shipped guidance, including an interactive resume from a human-only gate. A routine delegated choice still runs without a prompt.

  **Likely touchpoints:** `.github/copilot-instructions.md`, the existing planning, CI, review and autopilot question guidance identified by `InstructionLanguage.Tests.ps1`, their installed copies, the operator guide, direct-workflow architecture note and owning design notes. Use the existing source-first plugin sync sequence; no independent copy of the full protocol.

  **Constraints:** Do not change host controls, permission or execution plumbing. Preserve the existing numbered fallback, human stops and substantive choice semantics. Leave unrelated workflows and the product-base planning lifecycle alone.

  **Verify:** Compare both hosts' picker labels to the brief and a no-picker answer by number/label. Check delegated work has no prompt and a pending human gate stays blocked for dependent work only. Run the affected question/installed-parity cases and the ordinary current-source final review. Follow the [handoff boundary](assets/decisions.md) only after signoff and explicit admission.

  **Stop/escalate when:** A case needs new permissions, broader scope, or a change to an admitted promise. Do not silently relax evidence or substitute a different delivery route.

  </details>
