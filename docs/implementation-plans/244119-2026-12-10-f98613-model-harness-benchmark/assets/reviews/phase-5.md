## Source

127409e8eb742a74c452886884d7e874e39b37ac

## Scope

- .github/plugin/marketplace.json
- docs/architecture-notes/arch-direct-workflow.md
- docs/architecture-notes/arch-install-confinement.md
- docs/design-notes/architecture/autopilot-execution.design.md
- docs/design-notes/architecture/direct-workflow-core.design.md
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
- scripts/skalary/Compare-ModelHarnessBenchmark.ps1
- scripts/skalary/CoordinationJournal.psm1
- tests/evals/ModelHarnessBenchmark.Tests.ps1
- tests/evals/fixtures/model-harness-benchmark/README.md
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/current.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/source-coverage.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/current.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/source-coverage.json

## Completed tasks

- [x] Trace context-bound admission, helper evidence and replay guards — complete
- [x] Trace retained source compatibility and reproduce mixed evidence behavior — complete
- [x] Inspect instruction boundaries, documentation, generated bundles and checklist scope — complete

## Findings

- P2: scripts/skalary/Compare-ModelHarnessBenchmark.ps1 Read-SourceCoverage and coverageComplete conflate evidence kind with resource version by comparing (sha256, marker-or-null). Reproduced on the unchanged retained synthetic pair: changing only later-harness main skill coverage from canary to genuine origin and removing its marker changes sample tie to invalid/incomplete/incompatible, although projection/hash/requirements/citations are identical. Same-resource mixed observations within one trial also conflict. Genuine origins are preferred under DEC-12/REQ-11; compare hashes across all evidence and check marker conflicts only where markers exist, retaining all missing/mismatch/helper/citation guards.

## Verdict

findings
