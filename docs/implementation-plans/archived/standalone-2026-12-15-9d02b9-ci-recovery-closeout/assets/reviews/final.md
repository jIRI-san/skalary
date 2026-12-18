## Source

3699b721011fa3275dc384298f471cbed383e272

## Scope

- docs/architecture-notes/arch-direct-workflow.md
- docs/design-notes/architecture/autopilot-execution.design.md
- docs/design-notes/architecture/plan-workflow.design.md
- docs/implementation-plans/244119-2026-12-10-f98613-model-harness-benchmark/assets/coordination-f98613-catalog-20261215.jsonl
- docs/implementation-plans/244119-2026-12-10-f98613-model-harness-benchmark/assets/unattended-decissions.md
- docs/implementation-plans/standalone-2026-12-15-9d02b9-ci-recovery-closeout/assets/coordination-9d02b9-closeout-20261215.jsonl
- docs/implementation-plans/standalone-2026-12-15-9d02b9-ci-recovery-closeout/assets/unattended-decissions.md
- docs/implementation-plans/standalone-2026-12-15-9d02b9-ci-recovery-closeout/plan.md
- plugins/autopilot/agents/autopilot.agent.md
- plugins/autopilot/skills/autopilot/SKILL.md
- plugins/autopilot/skills/autopilot/scripts/CoordinationJournal.psm1
- plugins/continue-implementation/skills/ci/assets/app-coordinator.md
- plugins/continue-implementation/skills/ci/scripts/CoordinationJournal.psm1
- plugins/factory-loop/skills/ci/scripts/CoordinationJournal.psm1
- plugins/planning-execution-canvas/skills/planning-execution-canvas/scripts/CoordinationJournal.psm1
- scripts/skalary/CoordinationJournal.psm1
- tests/skalary/AppCi.Tests.ps1
- tests/skalary/CiCoordination.Tests.ps1

## Completed tasks

- [x] History-only closeout, owner source scope, and committed checklist transition — complete
- [x] Historical integration validation, normal resume, and journal authority separation — complete
- [x] Native bundle parity, worker handoff guidance, fixtures, and exact original closeout metadata — complete

## Findings

- P2 - Valid owner progress blocks closeout when plan.md is in the slice write scope (scripts/skalary/CoordinationJournal.psm1:1495). Close-CiJournalHistory requires a completed owner step but compares the reviewed SourceCommit to HEAD over the entire WritePath before checking CompletionCommit. Both real slices in the repair journal explicitly include plan.md; the actual catalog source-to-completion delta shows only the intended 7.2 checkbox change in that file and the same git diff --quiet path predicate returns 1. The original run happened to omit plan.md from its declared product paths. Neither positive fixture declares it (CiCoordination.Tests.ps1:305; AppCi.Tests.ps1:378). Validate that the source-to-completion checklist change is the assigned owner step only and that the current plan remains valid, then compare product paths separately; do not require a different reviewed source or remove the scope protection.
- P2 - History-only validation does not enforce the accepted slice repository binding (scripts/skalary/CoordinationJournal.psm1:1042-1055,1479-1483). The reader requires the repositories in the refs to agree and be declared, but derives the Git root from those refs without checking it is the repository assigned to the slice. Closeout consumes this validator alone, so a malformed prior integration pointing to another declared repository can be counted as an accepted prerequisite if its remaining checks pass. Normal restore does reject it via Add-CiAcceptedSlice (scripts/skalary/CiCoordination.psm1:1130-1131). Keep that invariant in the shared history validation so corrupt history is refused before a terminal append, as required by REQ-2.

## Verdict

findings
