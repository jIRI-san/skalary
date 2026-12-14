# Selected factory handoff

Use from the admitted plan/epic coordinator only, after [session setup](./plan-run.md) and
[owner-established acceptance](./coordination.md). This is instruction-only handback to the existing
native factory owner, not a new provider, adapter, deployment, repair, scheduler or runtime capability.
No factory selected means no factory calls, setup, chain creation or provider effects.
Session setup never scaffolds a factory.

## Bind the selected owner and original request

Require explicit factory selection and its effect-specific authority in the run agreement.
Inspect the actual factory owner through native session tools; discovery alone grants no takeover.
The separately enabled `factory-loop` package and its declared companions must match that owner's
admitted native publisher/revision. Do not auto-enable it, install dependencies, change configuration
or borrow this run's CI companion set as factory admission. Missing native resources or owner
capability stops the factory route with `42`, not a replacement implementation.

Give that owner the following conversational references, not a new handoff file/schema:

| Binding | Required owner check |
|---|---|
| Consumer and owner | Explicit project/repository, canonical consumer root and actual factory owner/session ID. Consumer state is never inferred from a plugin root or copied from another worktree. |
| Plan and criteria | Selected canonical plan ID, confirmation marker and criteria baseline commit, checked through installed CI `Test-PlanCriteriaBaseline`. Epic membership/rollup is not factory acceptance. |
| Accepted source | CI's original run/assignment and supported current acceptance/evidence references, actual branch and full reviewed source SHA. A message, idle worker, partial checklist or historical review is insufficient. |
| Chain and operations | Existing chain ID, current checkpoint stage/outcome and original request; actual pending operation ID, PR/check refs and artifact/approval refs when present. Missing refs remain missing, never guessed. |
| Provider and effects | Selected mode, project-owned command path/digest and provider/repository/required-check identity when applicable; separately scoped effect permission and stronger human boundaries. |

The factory owner reads its existing `.factory-loop/factory-loop.json` and
`.factory-loop/checkpoint.json` and reconciles these references with `originalRequest`:
`repoRoot`, `mode`, `provider`, `workItemId`, `planReference`, `branch`, `sourceSha`,
`criteriaBaselineCommit` and `criteriaMarker`. Current progress never replaces that original request.
Bind current source/criteria again before any effect; do not transplant CI acceptance onto a moved head.
For configured review layers retain the original cut, publication owner and per-layer operation/target
refs; two implementing plans do not create layers or authorize another chain.

## One finite visit, existing owner only

| Observed selection/setup/state | Disposition |
|---|---|
| No factory selected | Continue only admitted plan/epic CI work. Do not inspect unrelated factories or invoke setup/start/tick. |
| Selected consumer has no setup | Hand back to the factory owner's explicit setup preview. Inspect its exact paths and digest; apply requires separate operator approval of that preview. Preview approval is not apply, chain-start or provider permission. No session side effect. |
| Setup exists but no chain | Report no active chain. A new start needs separate explicit chain/effect admission through that owner; do not choose a chain ID, item, branch or source from epic capacity. |
| Existing selected chain and matching original refs | Observe its owner-established current state. If continuation is explicitly admitted, ask that same owner to resume one finite tick through its existing native entrypoint. Preserve the chain and operation IDs. |
| Another active chain in this project | Stop selected delivery with `42`; one active chain/project serializes delivery. Keep independently admitted implementation moving without creating per-plan chains. |
| Unknown owner/operation, missing acceptance/provider support, changed consumer/source/criteria or conflicting refs | Stop affected delivery with `42` and report the exact mismatch. Retain checkpoint, source and pending operation; no reset, new run/chain, blind retry or adapter construction. |

Only the existing factory owner invokes native `Setup-FactoryLoop.ps1 -Action preview` and, after
separate approval, `-Action apply -ExpectedDigest <preview-digest>` with the explicit `-RepoRoot`.
It owns separately admitted `Start-FactoryLoopChain.ps1` and `Invoke-FactoryLoopTick.ps1`; this outer
entry does not execute them. Same-key start compares the immutable original request, not later progress.
After an uncertain write the owner reconciles the same operation/provider identity or stops visibly;
another scheduled visit is not permission to repeat creation.

Each factory tick is finite, deterministic and zero-AI while waiting. Leave its existing scheduler
with its owner; `/unattended`'s native schedule observes sessions, not a second factory poller.
Two implementing plans are not two delivery chains. A blocked factory gate does not complete a plan
or prevent unrelated already-admitted CI work; dependents that require delivery still wait.

## Human gates and actual support

Live mode is pre-merge only through one separately qualified project-owned PR/check command.
The package ships no live GitHub/ADO connector. An owner-established `ready-for-human-merge`
requires the exact PR/head and named authoritative check; checkpoint prose alone is not current green.
Report ready for human merge, never merged, deployed, production-delivered or whole-plan complete.
Run-level merge permission cannot waive that human gate, even if the agreement names `main`.
The terminal chain does not poll or publish again to turn readiness into delivery.

Default loopback is simulated, including its deployment lifecycle; it is not live provider proof.
Human PR merge and fresh artifact-specific production approval remain mandatory. A prior approval
for another artifact/digest or a broad unattended grant cannot authorize promotion. No live deployment,
repair or issue closure is added by this handoff. Existing opt-in terminal feedback stays with the
factory owner and its original journal/run/source binding; outer observation does not send analysis.

Return actual consumer/owner/plan/source/criteria, chain/operation refs, observed state, supported
owner disposition, missing capability and remaining human gate to the coordinator's conversation.
Do not write another owner's checkpoint/journal or mark a human step. Local package and contract
proofs qualify these instructions only: they do not exercise App sessions, scheduling, model obedience
or live provider effects. The separately admitted single-plan and epic App demonstrations remain open.
