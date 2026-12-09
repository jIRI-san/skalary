# References

- [Epic 210d10](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md), Goal and
  Decomposition notes, inherited at `fbdca837f29d0807e2e7a06a5dd19f416ac50604`. Selected epic
  artifact accepted by the installed bounded reader; history is data, not authority to implement.
- [Direct workflow architecture](../../../architecture-notes/arch-direct-workflow.md),
  [plan workflow](../../../design-notes/architecture/plan-workflow.design.md),
  [direct workflow core](../../../design-notes/architecture/direct-workflow-core.design.md),
  and [focused local validation](../../../design-notes/project/ci-gates.design.md).
- [Planning guide](../../../operator-guide/planning.md), [implementation guide](../../../operator-guide/implementation.md),
  and [artifact catalog](../../../operator-guide/README.md).
- [CIP skill](../../../../plugins/create-implementation-plan/skills/cip/SKILL.md),
  [CIP decision protocol](../../../../plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md),
  [CI skill](../../../../plugins/continue-implementation/skills/ci/SKILL.md),
  [App coordinator](../../../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md)
  and [container coordinator](../../../../plugins/continue-implementation/skills/ci/assets/container-coordinator.md).
- Existing source readers: [`Get-PlanState.ps1`](../../../../scripts/skalary/Get-PlanState.ps1),
  [`PlanState.psm1`](../../../../scripts/skalary/PlanState.psm1),
  [`DirectWorkflow.psm1`](../../../../scripts/skalary/DirectWorkflow.psm1),
  [`CoordinationJournal.psm1`](../../../../scripts/skalary/CoordinationJournal.psm1),
  [`CiIssue.psm1`](../../../../scripts/skalary/CiIssue.psm1), and
  [`CiContainer.psm1`](../../../../scripts/skalary/CiContainer.psm1).
- Focused existing fixtures to reuse where they prove the concern:
  [decision details](../../../../tests/skalary/PlanIntent.Tests.ps1),
  [unattended issue handback](../../../../tests/skalary/UnattendedIssue.Tests.ps1),
  [plan state](../../../../tests/skalary/Get-PlanState.Tests.ps1),
  [coordination](../../../../tests/skalary/CiCoordination.Tests.ps1) and
  [focused supervision](../../../../tests/skalary/FocusedCommands.Tests.ps1).
- Bounded index: targeted terms returned epic `210d10`, archived epic `705e6c` (Goal,
  host-equivalent effort/complexity phrasing), and archived `d5ca36` (REQ-7,
  repository-maintenance recommendations). No index errors. The latter two are differently scoped
  snippets, not selected artifacts or authority. Current active instructions establish the
  complex-choice rule; the project operator guide and App CI test establish the existing execution
  decision-log spelling. Provider history `6e586b` stays with the provider child.
