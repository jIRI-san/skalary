## Source

4d330e0acfa3d0d30db52d4826ad134b16aad0c4

## Scope

- .github/plugin/marketplace.json
- docs/architecture-notes/arch-direct-workflow.md
- docs/design-notes/architecture/autopilot-execution.design.md
- docs/design-notes/architecture/direct-workflow-core.design.md
- docs/design-notes/architecture/plugin-evals.design.md
- docs/operator-guide/model-harness-benchmark.md
- plugins/autopilot/plugin.json
- plugins/autopilot/skills/autopilot/scripts/CiCoordination.psm1
- plugins/continue-implementation/plugin.json
- plugins/continue-implementation/skills/ci/SKILL.md
- plugins/continue-implementation/skills/ci/assets/app-coordinator.md
- plugins/continue-implementation/skills/ci/scripts/CiCoordination.psm1
- plugins/factory-loop/plugin.json
- plugins/factory-loop/skills/ci/scripts/CiCoordination.psm1
- plugins/planning-execution-canvas/plugin.json
- plugins/planning-execution-canvas/skills/planning-execution-canvas/scripts/CiCoordination.psm1
- scripts/skalary/CiCoordination.psm1
- tests/evals/ModelHarnessBenchmark.Tests.ps1

## Completed tasks

- [x] REQ-11/DEC-14 alignment, bootstrap association and continuation; all changed hunks covered — complete
- [x] Exact generated identity, manifests/catalog, compatibility and source-guard tests — complete
- [x] Static review only; live loading/routing/continuation unqualified; worker-reported tests include full-selector timeout and unknown overall budget — complete

## Findings

- P2 F1 - scripts/skalary/CiCoordination.psm1:415-456. Host-allocated evidence bound to recipient A can be consumed by an ordinary creation request when -Continuation is omitted, yielding a new recipient B. Source/epoch guards bind evidence, not the outgoing operation; wrong-recipient checks only run with the switch. Child startup checks cannot undo the initial dispatch. Require recipient-bound continuation for host-allocated evidence while preserving genuinely supported preallocated callers. Test omitted-switch refusal and non-consumption.
- P2 F2 - scripts/skalary/CiCoordination.psm1:211-224,258-266; tests/evals/ModelHarnessBenchmark.Tests.ps1:693-726. Bootstrap emits agent and cannot supply native functions.task agent_type, description and name. Completing/translating that map causes exact ObservedRequest comparison to reject the actual submission. The session kickoff shape does not cover task dispatch; positive synthetic tests do not check the full task schema. Locally support frozen actual task and session shapes, retaining marker-only prompts, role settings and actual host continuation qualification.

## Verdict

findings
