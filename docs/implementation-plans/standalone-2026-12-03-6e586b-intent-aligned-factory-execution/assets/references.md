# References

## Existing authority and ownership

- [Direct workflow](../../../architecture-notes/arch-direct-workflow.md), [factory loop](../../../architecture-notes/arch-factory-loop.md), [simplicity first](../../../design-notes/project/simplicity-first.design.md).
- [Foundation plan `0ffdf9`](../../standalone-2026-11-28-0ffdf9-factory-foundation-qz-pilot/plan.md): step 7.2 accepted; QZ live approval, implementation/PR and later tool retirement remain separate. Its intent was consulted as historical context, not as permission for a new run.
- [Skalary issue #40](https://github.com/jIRI-san/skalary/issues/40): issue-owned draft `e1dc74` on clean `main@9915b446`, pending confirmation and separate publication/admission. Do not duplicate its implementation or silently count an ordinary issue-linked PR as a live adapter proof.
- [Terminal feedback](../../../../plugins/continue-implementation/skills/ci/assets/terminal-feedback.md), [app execution](../../../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md), [container execution](../../../../plugins/continue-implementation/skills/ci/assets/container-coordinator.md), [factory pre-merge contract](../../../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md).

## What is already delivered on the current worktree

| Baseline | Keep, do not implement again |
|---|---|
| `43ee4346` | Integrated foundation through scoped QZ credential handoff and duplicate-start correction; no live QZ proof. |
| `010d9668` | `/cip` skips applicability only after a completed review explicitly reports no findings. |
| `c93f7b0d` | `/cip` names the first feasible vertical demonstration, environment and proof without an extra approval. |
| `16f9d0ee` | PR descriptions focus on intent, high-level approach and known limitations rather than validation tables or hashes. |

## Replay and external references

- Session evidence `cip-paired/results.md` and `outcome-boundary/findings.md` in the originating Skalary conversation. Historical prefix evidence: Klikety turns 399-401 (offline foundations outpacing a runnable path), Skalary turns 131-134 (coordinator proxy detour), turn 142 (legitimate duplicate-start fix). Use sanitized prefixes with no subsequent correction as input. Historical observations, not live enforcement proof.
- Paired trials: both fresh and retained workers passed 6/6 checks on both small tasks without operator redirection. In a separate checkpoint the missing coordinator acceptance produced a false pause; supplying it released the next approved outcome. No general timing or compaction conclusion.
- [CLI hook reference](https://docs.github.com/en/copilot/reference/hooks-reference): events can observe/deny specific calls; documented timeout behavior and host capability gaps forbid assuming universal enforcement.
- [GitHub stack API](https://docs.github.com/en/pull-requests/reference/stacked-pull-requests-apis-and-webhooks); [Azure Repos retargeting](https://learn.microsoft.com/en-us/rest/api/azure/devops/git/pull-requests/update?view=azure-devops-rest-7.1). Capability on a particular installation still needs verification.
