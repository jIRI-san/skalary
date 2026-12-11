# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): operator-selected manual comparison loop and child boundaries.
- [Plugin evals](../../../design-notes/architecture/plugin-evals.design.md): structural/Waza owners, isolation and existing qualification limits.
- [Eval separation contract](../../../architecture-notes/arch-eval-gate-separation.md): explicit premium evaluation and non-green missing evidence.
- [CI gates](../../../design-notes/project/ci-gates.design.md): focused deterministic versus explicit broad/premium routes.
- Likely touchpoints: `scripts/skalary/Invoke-WazaEvals.ps1`, `plugins/*/evals/`,
  `tests/evals/` and `tools/eval-tools.psd1`. Verify current pinned versions during `/cip`.
- Optional sibling input: [b9df62 - agent-tool-adequacy](../../244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md); not a prerequisite.
- [Model policy](../../../../tools/model-allowlist.psd1) and
  [App coordinator](../../../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md):
  desired Fusion tiers, retained direct bindings and local App High request. Installed
  `Read-SkalaryConfig.ps1 -Action show -Category models-reviews` was read on 2026-12-11;
  it supplies checkout policy, not effective runtime evidence. No configuration was changed.
- [Current CIP example](../../../../plugins/create-implementation-plan/evals/waza/tasks/phased-plan-with-req-risk.yaml):
  response-only planning rubric, not the requested App end-to-end loop.
- [Current CI example](../../../../plugins/continue-implementation/evals/waza/tasks/execute-step-atomically.yaml):
  real fixture step with prescribed sequence, not plan generation plus outcome-quality comparison.
- [Simplicity First](../../../design-notes/project/simplicity-first.design.md) and
  [direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): existing owners,
  actual human authority, bounded review and Git-backed final confirmation.
- Bounded history read on 2026-12-11: installed confined reader accepted f98613 Intent/Decisions and
  244119 EpicIntent, three artifacts total, with no diagnostics. Filtered index for benchmark/eval
  migration reported no errors; bounded coverage does not prove absence of other history.
- Coordination, 2026-12-11: Eval migration plan session reports 5bcf79 ownership of migration/shared
  runner/accounting and 0e0f61 ownership of incomplete-review recovery. Neither plan was treated as
  delivered capability or imported approval. Shared changes require explicit coordination.
- Native AI Credits Breakdown capability schema, inspected read-only 2026-12-11: day-range aggregate
  usage only, with session IDs excluded and no cap action. No usage values, private runtime state,
  credentials or paid execution were requested. Per-trial App accounting remains unqualified.
