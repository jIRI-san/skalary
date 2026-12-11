# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): operator-selected manual comparison loop and child boundaries.
- [Plugin evals](../../../design-notes/architecture/plugin-evals.design.md): structural/Waza owners, isolation and existing qualification limits.
- [Eval separation contract](../../../architecture-notes/arch-eval-gate-separation.md): explicit premium evaluation and non-green missing evidence.
- [CI gates](../../../design-notes/project/ci-gates.design.md): focused deterministic versus explicit broad/premium routes.
- Likely touchpoints: `scripts/skalary/Invoke-WazaEvals.ps1`, `plugins/*/evals/`,
  `tests/evals/` and `tools/eval-tools.psd1`. Verify current pinned versions during `/cip`.
- Optional sibling input: [b9df62 - agent-tool-adequacy](../../244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md); not a prerequisite.
