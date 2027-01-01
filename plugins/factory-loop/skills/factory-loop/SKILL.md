---
name: factory-loop
description: "Pick up and author GitHub issues or Azure Boards work items, report delivery progress, and operate a bounded factory loop with restart-safe publication and human merge and promotion gates."
argument-hint: "issues|setup|demo|tick|resume plus an explicit consumer repository path"
user-invocable: true
context: fork
---

# Factory loop

Bind `<factory-root>` to this loaded native skill's base. Execute its `scripts` directly; the
baseline closure stays in the plugin's native sibling `../ci/scripts`, never in consumer copies.
Enable the declared autopilot companion set from the admitted publisher/revision for repair launch.
Bundled terminal helper inventory: `.github/skills/ci/scripts/TerminalFeedback.psm1`.
Runtime binding remains native `../ci/scripts` or the retained plugin-owned dependency closure,
never the consumer copy.

Use only the [operator guide](./assets/operator-guide.md) section for the selected issues, setup, demo,
tick or recovery. Don't load live adapter contracts for a loopback demo. When `/cip` creates a plan for this loop, use the
[acceptance-authoring guidance](./assets/acceptance-authoring.md) as an optional project-owned
acceptance contract. Run every command against one explicitly selected repository; never infer the
consumer from the plugin installation directory.

## Issues and operator updates

The native skill owns issue discovery, populated issue authoring and operator-facing lifecycle
updates across consumers. Do not ask each project to implement these in an adapter. Use the
[shared GitHub issue workflow](./assets/operator-guide.md#shared-github-issue-workflow) and native
`scripts/Publish-FactoryLoopGitHubIssue.ps1` for GitHub, or the
[Azure Boards workflow](./assets/operator-guide.md#azure-boards-workflow) for Azure DevOps Services.
Project adapters still own builds, deployment and
telemetry. This agent workflow is separate from the deterministic zero-AI tick.
For every agent-driven live tick/resume with a tracked GitHub issue or Azure Boards work item, also read the shared workflow
section and report newly verified transitions before handback under the existing publication
delegation. Reporting is not limited to the `issues` entry point. Raw script-only ticks do not
invoke this agent workflow or gain publication permission.

Select the consumer root, provider/repository, owner and run explicitly. Reuse an existing
issue when it covers the work; otherwise author its intent, acceptance criteria and relevant
context from the operator's request or verified regression. Never invent work from an empty
placeholder. If the goal is missing, ask for it rather than treating issue text as execution
authority. A scoped publication delegation covers routine lifecycle comments for that run:
do not add a per-comment digest gate. Without it, show the proposal and request publication
permission. Do not infer publication authority from intake, installation, or this skill loading.

Read fresh issues and approval events, resolve their origin from trusted records, and use
`Invoke-FactoryLoopPersonalIntake` before work. Automation-created issues still need the exact
separate owner `Approved for processing` event. A matching account is not proof of human origin;
unknown provenance needs operator clarification, not automatic pickup. Admission does not replace
ordinary `/cip` confirmation and `/ci` execution admission.

Once work is admitted and actually starts, post one `GHC: Picked up` comment with its plan/run.
Report `PR ready` only for current validated readiness, `Blocked` with the reason and next human
action, `Merged` only after verified human merge, and `Test accepted` or `Regression detected`
only from identity-bound deployment/observation evidence. Include the relevant PR or evidence
link. No generic "done" for these distinct milestones, no comment every poll, no automatic issue
closure. Keep operational logs out of the issue. Report only stages this run has actually reached;
missing post-merge evidence cannot be replaced with a ready PR or a green rollout.

Use stable run/issue/stage/evidence operation IDs and retain the original proposal for resume.
Read-only reconciliation adopts the original object; uncertain publication stops without another
create. Preserve the consumer publication record and author-written issue content. New comments
never count as processing approval or authorize repair, merge or deployment. Running continuously
still needs a separately selected existing scheduler; this route adds none.

## Setup

Start with the [consumer setup checklist](./assets/operator-guide.md#install-and-bootstrap) to
select a route and preflight the worker. Preview, inspect the planned paths and digest, then apply
only the approved preview to the same consumer:

```powershell
<factory-root>\scripts\Setup-FactoryLoop.ps1 -Action preview -RepoRoot <consumer>
# After explicit approval of the preview:
<factory-root>\scripts\Setup-FactoryLoop.ps1 -Action apply -RepoRoot <consumer> -ExpectedDigest <digest>
```

Setup writes only missing project-owned files. Plan-baseline scripts execute from the native payload.
It never stores credentials, copies skills or overwrites existing consumer content.
For an idea, use `/cip` to create and confirm a plan; for a prepared plan, verify its confirmation
before ordinary `/ci` admission.

For test starters, pass the same `-Runtime podman` or `-Runtime kubernetes` to preview and apply.
Incomplete target and behavior inputs block use. Setup does not authorize runtime effects,
machine startup or a live demonstration.

## Local demo

Create a disposable project explicitly outside the consumer working tree:

```powershell
<factory-root>/scripts/New-FactoryLoopDemo.ps1 -Action create -DemoRoot <empty-temp-directory> -ConsumerRoot .
```

After committing an application fix on a `feature/*` branch, review the exact source SHA and explicitly
merge it:

```powershell
<factory-root>/scripts/New-FactoryLoopDemo.ps1 -Action merge -DemoRoot <demo-directory> -Branch feature/fix-discount -ExpectedSourceSha <reviewed-sha> -ConfirmMerge
```

The demo merge is a real local Git merge. Test and production use the same digest-pinned artifact;
later working-tree changes cannot replace that artifact.

Factory repair creates a separate `factory-repair/<incident>/<attempt>` branch after an authorized
repair invocation. Once the fix is committed and its source SHA reviewed, register that successor PR
and use the same explicit merge command:

```powershell
<factory-root>/scripts/Register-FactoryLoopRepairPullRequest.ps1 `
  -RepoRoot . -IncidentId <incident-id> -BuildLineageId <stable-lineage-id> `
  -Branch factory-repair/<incident-id>/<attempt> -SourceSha <reviewed-sha>
<factory-root>/scripts/New-FactoryLoopDemo.ps1 -Action merge `
  -DemoRoot <demo-directory> -Branch factory-repair/<incident-id>/<attempt> `
  -ExpectedSourceSha <reviewed-sha> -ConfirmMerge
```

## Tick and resume

For implementation tradeoffs, apply the admitted CI/autopilot confirmed-agreement rule: Must stays
operator-owned; Should goes to the existing implementation orchestrator for a confirmed alternative,
omission with reason and operator notification, or escalation; Could stays implementor-owned within
the agreement. The deterministic tick is not a new decision owner. Routine in-bounds work and
confirmed alternatives need no repeat prompt. Unclassified plans gain no inferred priority or
omission authority.

Optional omission cannot cross an explicit limit, bypass a human-only gate or invalidate a Must.
Changing a limit retains its existing owner's authorization; do not silently add a conflicting
library or build a large bespoke substitute. An unavailable operator blocks affected work and
dependents only; independent admitted work may continue. Factory/repair discretion does not override
this boundary, human merge or artifact-specific production approval. Return requirement/step,
deciding role, reason and consequence through the existing owner record and handback; an omission
is neither a successful repair nor passing functional evidence or checklist/completion authority.

After selecting a confirmed plan and a feature branch whose exact source SHA you reviewed, initialize
one chain and invoke one tick:

```powershell
<factory-root>/scripts/Start-FactoryLoopChain.ps1 -RepoRoot . `
  -ChainId <stable-id> -WorkItemId <provider-id> -PlanReference <plan-id> `
  -Branch feature/<branch> -SourceSha <full-commit-sha>
<factory-root>/scripts/Invoke-FactoryLoopTick.ps1 -RepoRoot .
```

The chain start re-runs `Test-PlanCriteriaBaseline` from the native plugin's bundled closure.
`Invoke-FactoryLoopTick.ps1` performs one finite deterministic poll. It never invokes an agent while
waiting. Invoke it again from a personal scheduler or after restart. One active chain per project is
allowed; a missing, malformed, changed-head, or unidentifiable adapter result pauses the chain
instead of guessing or retrying a write.

Default mode remains the full simulated loopback lifecycle. Explicit `mode: live` and a project-owned
`preMerge` provider/check configuration normally enable only PR reconciliation/publication and head-bound checks.
Green ends at `ready-for-human-merge`; no repair, merge, deployment or item closure follows.
Same-key starts compare the immutable original request, not later progress. After uncertain
publication, a subsequent tick adopts exactly one matching PR or stops without another create.
Pass the admitted native `-Feedback` argument set from the existing terminal facility to tick.
Only readiness or terminal failure records the factory observation and invokes the keyed Phase 6
handoff. The native owner commits bounded journal-only snapshots and dispatch intent automatically,
without moving the product head or staging unrelated content. The chain stays bound to one admitted
journal run; unavailable feedback remains pending without altering delivery. See the operator guide.

An explicitly authorized start with `-TestDelivery` additionally pins the Podman target/config and
consumer command hashes. At readiness it retains the chain reservation. Only explicit tick
`-ContinueTestDelivery` plus authoritative human merge/source proof admits the test path. Ordinary
ticks then verify merge snapshot/image identity, functional acceptance and bounded observations,
ending at test-accepted or failure. No production, repair, publication, closure or second feedback
handoff follows. A default chain cannot be upgraded later. To free a local validation slot, follow
the [consumer-owned recycling procedure](./assets/operator-guide.md#recycle-a-local-validation-slot);
the test verdict does not authorize cleanup.

Factory repair uses the existing host-mode `/ci` launcher only after ordinary initial admission and
explicit repair authorization. Pass `-FactoryRepair -FactoryRepairPhase <phase-number>` for one
identified failed build or confirmed deployed defect. The original criteria baseline is revalidated,
repair limits are reserved before invocation, and repair cannot edit criteria or checklist state.
Each repair gets a separate successor PR and source SHA; the chain repeats test acceptance and
production gates for its new artifact. Human PR merge and artifact-specific production approval
remain required.
