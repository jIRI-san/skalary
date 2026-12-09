## Source

6c372ed94e076790c96b219e5459b61727d46d81

## Scope

- .github/plugin/marketplace.json
- docs/architecture-notes/arch-direct-workflow.md
- docs/design-notes/architecture/plan-workflow.design.md
- docs/design-notes/architecture/review-reporting.design.md
- docs/implementation-plans/210d10-2026-12-05-0ebae0-planning-execution-workflow/assets/decisions.md
- docs/implementation-plans/210d10-2026-12-05-0ebae0-planning-execution-workflow/assets/intent.md
- docs/implementation-plans/210d10-2026-12-05-0ebae0-planning-execution-workflow/assets/requirements.md
- docs/implementation-plans/210d10-2026-12-05-0ebae0-planning-execution-workflow/assets/risks.md
- docs/implementation-plans/210d10-2026-12-05-0ebae0-planning-execution-workflow/plan.md
- docs/operator-guide/implementation.md
- docs/operator-guide/planning.md
- plugins/autopilot/plugin.json
- plugins/autopilot/skills/autopilot/scripts/Add-WorkflowNote.ps1
- plugins/autopilot/skills/autopilot/scripts/Get-PlanState.ps1
- plugins/continue-implementation/plugin.json
- plugins/continue-implementation/skills/ci/SKILL.md
- plugins/continue-implementation/skills/ci/assets/app-coordinator.md
- plugins/continue-implementation/skills/ci/assets/container-coordinator.md
- plugins/continue-implementation/skills/ci/scripts/DirectWorkflow.psm1
- plugins/continue-implementation/skills/ci/scripts/Get-PlanState.ps1
- plugins/create-implementation-plan/plugin.json
- plugins/create-implementation-plan/skills/cip/SKILL.md
- plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md
- plugins/create-implementation-plan/skills/cip/assets/plan-template.md
- plugins/create-implementation-plan/skills/cip/assets/workflow-guidance.md
- plugins/repository-maintenance/plugin.json
- plugins/repository-maintenance/skills/rcs/scripts/Get-PlanState.ps1
- scripts/skalary/Add-WorkflowNote.ps1
- scripts/skalary/DirectWorkflow.psm1
- scripts/skalary/Get-PlanState.ps1
- tests/skalary/Get-PlanState.Tests.ps1
- tests/skalary/PlanAssets.Tests.ps1
- tests/skalary/PlanWorkflow.Tests.ps1

## Completed tasks

- [x] REQ-1 through REQ-3: publication separation, retained planning follow-up, estimates — complete
- [x] REQ-4 through REQ-7: execution handoffs, infeasible routes, observable progress and proof budget — complete
- [x] REQ-8 and REQ-9: read-only source authority, generated references and package parity — complete

## Findings

- P2 / REQ-9: Criteria-baseline refusal after successful plan resolution still emits an ID-only operator diagnostic. A resolved draft with no planning-confirmed marker reaches the throw at `scripts/skalary/DirectWorkflow.psm1:112` (same line in the native CI bundle). The resolved record already contains the canonical slug, but the message interpolates only `.Plan.Id`; the same omission occurs at lines 123, 127, 133 and 137. The passing HumanPlanReferences fixture checks Get-PlanState and Add-WorkflowNote, not this admission failure. Pair the resolved ID and slug in these messages without changing admission or machine formats.

## Verdict

findings
