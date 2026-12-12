## Source

023fa3de4efe1eb46af10324f5c17e22a326a9fc

## Scope

- .github/plugin/marketplace.json
- docs/architecture-notes/arch-direct-workflow.md
- docs/architecture-notes/arch-install-confinement.md
- docs/design-notes/architecture/autopilot-execution.design.md
- docs/design-notes/architecture/plugin-evals.design.md
- docs/design-notes/architecture/plugin-registry.design.md
- docs/implementation-plans/244119-2026-12-10-f98613-model-harness-benchmark/plan.md
- docs/operator-guide/model-harness-benchmark.md
- plugins/autopilot/agents/autopilot.agent.md
- plugins/autopilot/plugin.json
- plugins/autopilot/skills/autopilot/SKILL.md
- plugins/code-review/agents/cr.agent.md
- plugins/code-review/plugin.json
- plugins/code-review/skills/cr/SKILL.md
- plugins/continue-implementation/plugin.json
- plugins/continue-implementation/skills/ci/SKILL.md
- plugins/continue-implementation/skills/ci/assets/app-coordinator.md
- plugins/continue-implementation/skills/ci/scripts/CiCoordination.psm1
- plugins/continue-implementation/skills/ci/scripts/CoordinationJournal.psm1
- plugins/create-implementation-plan/plugin.json
- plugins/create-implementation-plan/skills/cip/SKILL.md
- plugins/design-review/agents/dr.agent.md
- plugins/design-review/plugin.json
- plugins/design-review/skills/dr/SKILL.md
- plugins/factory-loop/plugin.json
- plugins/factory-loop/skills/ci/scripts/CiCoordination.psm1
- plugins/factory-loop/skills/ci/scripts/CoordinationJournal.psm1
- scripts/skalary/CiCoordination.psm1
- scripts/skalary/CoordinationJournal.psm1
- tests/evals/ModelHarnessBenchmark.Tests.ps1

## Completed tasks

- [x] Projected source contract, role origins and handoff — complete
- [x] Expected binding, journal resume, and separately gated App qualification — complete

## Findings

- REQ-10 (4.2/5.1): Test-CiBenchmarkSource accepts any projected skill observation and checks only supplied rows, not the executing role skill/helper requirements or skill selectors. Request and journal fixtures pass with only CI skill and agent observations, so missing child-local role evidence does not stop the binding. Require a caller-selected origin set independent of observations. Reconcile adjacent model-routing instructions with the same project source/selector exception and carry both expected bindings.

## Verdict

findings
