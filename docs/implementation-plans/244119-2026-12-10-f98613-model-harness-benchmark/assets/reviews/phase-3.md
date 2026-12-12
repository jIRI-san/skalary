## Source

9e26767ebeb915ba78a5025a48724af035e00584

## Scope

- docs/design-notes/architecture/plugin-evals.design.md
- docs/implementation-plans/244119-2026-12-10-f98613-model-harness-benchmark/plan.md
- docs/operator-guide/model-harness-benchmark.md
- scripts/skalary/Compare-ModelHarnessBenchmark.ps1
- tests/evals/ModelHarnessBenchmark.Tests.ps1
- tests/evals/fixtures/model-harness-benchmark/README.md
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/campaign.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/current.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/evidence.md
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/grades.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/implementation.diff
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/outcomes.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/later-harness/plan.md
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/campaign.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/current.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/evidence.md
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/grades.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/implementation.diff
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/outcomes.json
- tests/evals/fixtures/model-harness-benchmark/evaluator/synthetic/retained-baseline/plan.md

## Completed tasks

- [x] Historical identity, separate accounting and structured compatibility — complete
- [x] Portable citations, immutable history and snapshot confinement — complete

## Findings

- Display-Path accepts the absolute result returned by Path.GetRelativePath for valid disjoint roots on different Windows volumes. Input-relative checks do not check this computed output. Such reports contain absolute machine paths and are not portable under REQ-8/RISK-9. Refuse non-relative computed citations without changing history or mounting drives.

## Verdict

findings
