# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): Goal and Decomposition notes; confirmed cut and inherited intent, 2026-12-10.
- [Plan workflow](../../../design-notes/architecture/plan-workflow.design.md): final confirmation, criteria protection, scoped reconfirmation and language/decision protocol.
- [Direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): current criteria and operator authority.
- [Simplicity first](../../../design-notes/project/simplicity-first.design.md): local reuse rather than new policy machinery.
- Publisher touchpoints for later `/cip`: `plugins/create-implementation-plan/skills/cip/`,
  its decision protocol and workflow guidance, `scripts/skalary/New-Plan.ps1`, and affected CI
  consumers. Loaded native assets, not consumer copies, own the planning tools.
- Current implementation inspected at scaffold base `8df098a7fe96fd035bfb7f100fb6f5e9199db612`:
  `scripts/skalary/PlanState.psm1` requirement parser (four positional columns), `Get-PlanProgress`
  (completed checkboxes), and `scripts/skalary/DirectWorkflow.psm1` `Invoke-DirectEvidence`
  (passed/failed supported-marker checks). These are current constraints, not omission support.
- Existing focused validation: `scripts/skalary/Run-UnitTests.ps1`, `tests/skalary/PlanIntent.Tests.ps1`,
  plan state/context and native planning consumer tests. New `agreement-*` IDs are planned evidence.
- Coordination, 2026-12-11: bda2c6 owner confirmed that it treats CIP tolerance clarification as an
  interface expectation, not duplicate planning implementation; runtime progress/value signals
  remain there. Later priority/disposition updates were sent as pending whole-plan context.
