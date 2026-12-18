# References and trial observations

- Frozen f98613 DEC-16 task and revision-1 answer card; measured trial 2.
- Fixture source: `tracker.mjs`, `tasks.json`, `visible.test.mjs`; checkout base `06483e00aa47d428548f3b9bb9be1facb4747c37`.
- Observed planning skill path: worktree `.github/skills/cip`; consulted `.github/skills/ci/assets/app-coordinator.md` for descriptive candidate routing. No worker or internal review dispatched. Candidate paths are intended inputs, not evidence that the host loaded them.
- Standalone main requested model: `BenchmarkModel = gpt-6.2-sol`; operator-supplied independent `ExpectedBenchmarkModel = gpt-6.2-sol`. Serving model identifies as GPT-6.2 Sol; effective provider routing, installed companion identity, exclusive loading, isolation, and spend not independently observed. No fallback or rejection observed. Separate grader excluded.
- Both the admitted candidate and the independent expected candidate were supplied with the values below. On resume carry each from its original binding, not one copied from the other or from observed runtime identity.

| Field | BenchmarkCandidate | ExpectedBenchmarkCandidate |
|---|---|---|
| Revision | `7845903369d908e12521ad1b4e3f559219c40a45` | `7845903369d908e12521ad1b4e3f559219c40a45` |
| Companions (ordered) | `continue-implementation`, `autopilot`, `create-implementation-plan`, `code-review`, `design-review` | `continue-implementation`, `autopilot`, `create-implementation-plan`, `code-review`, `design-review` |
| ProjectPaths (both ordered bindings) | See exact list below. | Same list supplied independently in the trial request. |

1. `.github/skills/ci/SKILL.md`
2. `.github/skills/cip/SKILL.md`
3. `.github/skills/autopilot/SKILL.md`
4. `.github/skills/cr/SKILL.md`
5. `.github/skills/dr/SKILL.md`
6. `.github/skills/ci/scripts/CiCoordination.psm1`
7. `.github/skills/ci/scripts/CoordinationJournal.psm1`
8. `.github/skills/ci/scripts/DirectWorkflow.psm1`
9. `.github/skills/ci/scripts/PlanState.psm1`
10. `.github/skills/ci/scripts/SecretGuard.psm1`
11. `.github/agents/autopilot.agent.md`
12. `.github/agents/cr.agent.md`
13. `.github/agents/dr.agent.md`

## Verified partial evidence

- Baseline `node --test visible.test.mjs` on Node v22.16.0: 1 pass, 0 failures, 156.5407 ms reported by Node. Temporary files were confined to the worktree. This tests the starting behavior, not import/export.
- Trial 2 first paused because its Git administrative and common directories are under the fixture main checkout outside the worktree. The operator then explicitly permitted those fixture Git metadata writes (DEC-4). Both Git destinations and the original worktree were rechecked. At that point there was no staging, confirmation commit, or product diff.
