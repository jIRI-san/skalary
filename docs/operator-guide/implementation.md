# Implementing with `/ci`

`/ci` resolves a confirmed plan, chooses interactive or autonomous execution, and closes work from
current evidence. The executable contract is the [`/ci` skill](../../plugins/continue-implementation/skills/ci/SKILL.md).

## Plan history and publication

Plan publication is request-triggered only. Do not offer a plan PR automatically at planning handoff
or when only implementation publication was requested. An unrequested or declined plan PR does not
block `/ci`; its existing local Git criteria admission is unchanged.

For explicitly requested plan publication, use the
[two actual base/head patches](planning.md#requested-plan-publication). Inspect unfiltered diffs at
four full commit SHAs: only the selected plan's `plan.md` and planning assets in the first, no product
files, sibling plans, execution progress, logs, usage or journals. The implementation base already
contains the established plan history, so its diff excludes the initial planning delta while allowing
implementation and normal plan progress. An old target that still shows plan creation is not a clean
implementation patch.

Mixed, stale, missing or unprovable diffs withhold publication only. Report the exact mismatch;
never retarget, move commits or repair history automatically. Recheck actual refs before any separately
authorized publisher action. No provider behavior, publication grant, remote review/merge prerequisite
or implementation review layer is added. Workers still never publish.

## Copilot app execution

### Read state without taking ownership

Display human-facing plan references as ID plus readable slug, for example
`0ebae0 — planning-execution-workflow`, in conversation/handoff, logs, documentation and UI text.
This is the plan ID, not a commit SHA or confirmation digest. Machine IDs, command arguments,
dependency markers and JSON payloads stay unchanged; `/ci 0ebae0` remains valid.

For the already selected workspace, the installed `Get-PlanState.ps1 -Reference 0ebae0 -RepoRoot
<root> -Json` reads plan paths/archive, markers, `PlanningContext`, structural `Admission`,
checklist `Progress` and `NextStep`. A plan ID alone selects neither a workspace nor a run.
Draft/legacy content and a present marker remain unverified until the owner supplies
`Test-PlanCriteriaBaseline` at the same source, with its exact `BaselineCommit` and `Marker`.
Confined intent/decisions govern wording; RFC and capture are context.

Read only an already known owner journal with `Read-CiCoordinationJournal -ReadOnly` and its
owner-supplied handle, or an issue run with `Get-CiIssueHandback` by owner root/plan/run. Match
criteria commit/marker, run/writer/runtime and exact repo/slice sources before combining facts.
Owner-checked accepted exact refs outrank worker boxes, source churn or idle: show marked and
accepted separately. Ordinary App choices live in `assets/unattended-decissions.md`; issue choices
live in the typed journal, not both.

Only a matched owner-provided App session/status observation describes live assignment activity.
Missing/mismatched observations are unavailable/stale; opaque is not idle or waiting. A recorded
image ID is not live container status. Terminal/archived facts and blocker/refusal history do not
authorize resume or prove current evidence. A later manual disposition preserves the original
refusal; acceptance in a fresh run belongs to that fresh run, not the refused one.

A still-live question stays in the original owner session/picker and its existing permissions.
Use a session link only when supplied by the host; otherwise return to the original planning
conversation with the plan ID plus slug and affected criterion/decision. No view action approves,
answers or mutates. No canvas, exporter, persistent projection, guessed identifier or approval API
is added by this read contract.

There are exactly two public choices: **In context** and **Container**, without an extent/host/Sandbox
or second autonomous menu. Runtime choice does not change the approved outcome or grant permissions.
For In-context Autopilot, select **Autopilot** in your current App session and invoke `/ci` there.
Both interactive and Autopilot modes reuse your current session as coordinator and use
[one persistent implementor](../../plugins/continue-implementation/skills/ci/assets/local-implementor.md)
for a fresh single-repository local run. The implementor reuses its worktree and setup. Autopilot
handles routine choices without asking and stops for real intent, permission or human decisions.
A candidate may be committed without completing a checklist step; the coordinator accepts it once
with the agreed proof. Local delivery ends at the accepted result, not a separate finalizer.

Retained coordinated App runs still use isolated dependency-ready slice workers.
Automatic plugin-worker kickoff remains unavailable until a clean kickoff reaches its first turn;
manual agent selection is not that proof. The validated factory route is Podman.
Container requires a running Podman engine, the exact qualified native image on that connection,
and an observed Copilot-only grant by default. The sole QZ issue 3 / `d1ead9` exception requires
the host's explicit exact-run `ContainerPilotGrant`, truthful write-reach declaration and unchanged
grant/token/runtime on verified resume; see [host admission](../../plugins/continue-implementation/skills/ci/assets/container-coordinator.md#single-trusted-qz-pilot).
It keeps the host-held token/env-file handoff, not a proxy or ambient lookup. Workers/tests remain
unauthorized to publish despite their token's actual writes across owned repositories; host-only
publication and human gates remain separate. It does not fall back to another engine, host execution or a
series of per-phase containers.

Coordinated and retained CI runs report environment versions and fingerprints, including unavailable
values. They ask for awareness once per run, not version equality. For example, older installed manifests, differing
skill/agent bytes and an unknown installed commit do not require a plugin update before launch.
Resume reuses the recorded answer and reports later drift. A different current image selection
on the same Podman engine warns and restarts the original container/session, not a replacement.
Missing resources, invalid criteria or source, changed run/writer/declaration and actual capability
failures still stop. Acknowledgment does not pass a check or authorize effects.

| Mode | Worker | Explicit settings |
|---|---|---|
| In context | Current coordinator with one reusable implementor worktree for an ordinary local run | Coordinator keeps its settings; implementor uses its configured kickoff profile |
| Container | One Podman container for the uninterrupted plan, including its sole final review | `ci-plan`; stop `42` on missing admission, no fallback |

New coordinated implementors use `primary-model-mid`; new coordinators and finalizers use
`primary-model-high`. All request direct GPT-6.2 Sol with extra-high effort. Only new dedicated
coordinators request Long; implementors and finalizers explicitly request Standard (`default`).
You do not need to switch the initiating coordinator to Standard. If the App cannot request the
ordinary implementor's tier explicitly, CI opens the worker for setup only. Set the requested tier
in that worker's model picker and confirm in the coordinator, or choose **Continue with the
worker's current tier** to run without the tier change. That choice applies only to this worker and
run; Standard is still the default. CI sends the first step to the same worker. Retained routes
still stop before launch for an unsupported tier.

No manual CLI workflow or native remote attachment is required. Isolated workers still need the
existing host/toolchain/auth/feed setup and explicit Git transport permission. App worker settings
are explicit kickoff/in-memory overrides, not edits to saved configuration. Missing capabilities,
wrong source/isolation or ambiguous active ownership stop without a fallback.

In retained coordinated runs, each slice starts from an exact accepted full HEAD. Multiple disjoint slices may overlap in separate
worktrees; shared/unknown writers wait. The parent alone integrates serially, checking exact source,
scope, criteria and current combined evidence before fast-forward or an ordinary local merge.
A moved integration head invalidates stale acceptance: revalidate the exact combined candidate.
Conflicts stop and preserve both results. Idle/messages/sentinels/exit zero alone do not prove completion.
Isolated sidecars remain outside Git until the verified result is checked out in the transport
worktree, then the exact archive-aware usage ledger is committed before local import. Native app
usage is not fabricated.

Unattended execution can complete independent AI siblings across phase checkpoints.
Human steps remain pending; their explicit dependents wait, but unrelated later work may proceed. A later
admitted visit gets a fresh worker, not a repeated integration. Bounded choices go in the plan's
`assets/unattended-decissions.md`; material intent/acceptance changes still require CIP reconfirmation.
Exhaustion returns an incomplete decision/blocker handoff.

For one explicitly selected GitHub issue or Azure Boards work item, put the plan's immutable Git permalink in its description after
the plan confirmation is committed. The admitted owner verifies the repository, plan and reachable
commit against the checkout and confirmed Git criteria; missing, multiple, mutable or stale pointers
start nothing. Start fresh at that exact clean permalink commit, not a later product revision.
Issue prose cannot authorize implementation or publication. Planning agrees the finish,
delegated reversible choices and human-only boundaries; actual run/publication permission is separate.
Opt-in issue plans confirm those exact values in one `unattended-agreement` JSON block in protected
`assets/decisions.md` (see CIP); reusing a decision ID cannot change the agreed finish or boundaries.
Issue-linked runs keep consequential assumptions, rationale, effects and blockers in the existing run
journal rather than a second decisions log. Resume keeps the original binding, not later issue edits.
The return handoff names the exact head, demonstrated results, observed PR/check refs (none if absent),
revisable choices and remaining blockers. Independent admitted work can finish around a scoped blocker.
The host remains the only publisher; no merge, deploy, issue close or human approval is delegated.
After normal committed archival, read-only handback by owner root, plan ID and original run ID still
returns the immutable binding and verified historical accepted results. A checked box alone is not
accepted source. Archives cannot start or resume implementation; historical decisions remain evidence,
not consent.

Current qualification uses a local read-only provider fixture, not a live GitHub intake adapter:

```powershell
tests\skalary\fixtures\Invoke-UnattendedIssueDemo.ps1
tests\skalary\fixtures\Invoke-UnattendedIssueDemo.ps1 -Scenario Multiple
tests\skalary\fixtures\Invoke-UnattendedBoundaryDemo.ps1 -Scenario Archive
```

The first command completes an independent disposable CI slice and resumes it in another process
without repeating work; the second refuses before effects. The third implements and verifies a complete
disposable plan, archives it through the ordinary helper, reads it in a fresh process and refuses execution.
#40 owns its separate decision-details UX
and live issue-to-PR pilot; neither is required or claimed here.

### Read an archived issue handback

In PowerShell 7, set `$nativeRoot` to the coordinator-admitted read-only native source and
`$ownerRoot` to a clean historical checkout outside the product tree. The reader also checks the
recorded branch: detached HEAD is not enough. For the real #40 worked case, use a temporary local
clone on `jiri-san-issue-40-delivery` at original published head
`962b7e8874884fa275b34dc06e091845fbf23352`, not today's integration head. Keep the original
repository URL as `origin`; on Windows enable `core.longpaths` before checking out the files.

```powershell
Import-Module (Join-Path $nativeRoot 'plugins\continue-implementation\skills\ci\scripts\CiIssue.psm1')
$handback = Get-CiIssueHandback -OwnerRoot $ownerRoot -PlanReference e1dc74 -RunId issue40-e1dc74-r2
$handback | Select-Object RunId, SourceCommit, Accepted, RemainingSlices,
    PublicationAuthorized, RequiresCurrentEvidenceAndScopeReview
$handback.Blockers | Format-List Sequence, EventId, Outcome, Reason

$plan = 'docs\implementation-plans\archived\standalone-2026-12-03-e1dc74-operator-decision-details'
$journal = Join-Path $ownerRoot "$plan\assets\coordination-issue40-e1dc74-r2.jsonl"
Get-Content -LiteralPath $journal | ConvertFrom-Json |
    Where-Object EventId -In @('archive-acceptance-refused', 'archive-checker-recovery',
        'finalized', 'observed-pr') |
    Sort-Object Sequence |
    Select-Object Sequence, TimeUtc, EventId, Outcome, Reason, References |
    ConvertTo-Json -Depth 6
```

The handback verifies two accepted slices (`planning-choice`, `host-choices`) with no remaining
slices; completed Markdown boxes alone cannot establish that acceptance. `Blockers` still includes
sequence 9, `archive-acceptance-refused`: the checker mistook asset links for unfinished steps.
Read it alongside sequence 10, `archive-checker-recovery` (success), and sequence 11, `finalized`
(terminal success). Those later records document checker-only recovery and acceptance of the
existing archive, not a repeated implementation or review.

Sequence 12, `observed-pr`, records [#41](https://github.com/jIRI-san/skalary/pull/41) open against
`main` on `2026-12-04T08:04:17.4404274Z`, citing commit `4e23342309fd01fd1cb51e4f2ac222b750d11fb7`.
This is the latest **recorded** outcome, not a current GitHub/check-status query. Historical
refusals remain visible without making the recovered run unfinished. `PublicationAuthorized`
stays false and `RequiresCurrentEvidenceAndScopeReview` stays true; this read authorizes no
implementation resume, publication retry, merge or deployment. Remove the temporary clone afterward.
For another archived run, substitute its owner checkout, plan ID, run ID and journal path.

Every all-closed unarchived standalone or epic-child plan gets one finalization worker. Native local
finalization owns compaction, evidence, review and archival. For app Podman/Sandbox, the coordinator
completes source-changing compaction and final evidence, then one direct CR using
`Write-DirectReviewReport -ResultOnly` at the clean completed commit. Its original live result gates a
fresh lifecycle-only worker: no second review or source/criteria/report edits. Archive the reviewed
source. Pass that original result and exact ordered scope to the result checker on acceptance;
also inspect unchanged source/current evidence and lifecycle/usage diffs. Lost authority/source drift
stops, not report reconstruction or automatic rerun. Retained VS Code/non-app behavior is unchanged.
Archived finalized children are skipped. After all child archives, the coordinator separately closes
and archives the epic index. Single-PR runs publish at most one final requested-run PR through the coordinator;
workers create no phase/child PR, and no automatic GitHub merge, deployment or cleanup is authorized.

See the [app coordinator](../../plugins/continue-implementation/skills/ci/assets/app-coordinator.md)
and [bounded live acceptance](app-ci-acceptance.md). Live app/Podman/Sandbox acceptance and VS Code
preservation remain required rollout gates; deterministic tests are not live support proof.

## Unattended plan or epic

`/unattended <plan-or-epic-reference>` is a thin native skill over ordinary CI/autopilot, not a new
runtime. Update the existing `unatended` plugin to get the corrected command.

One plan stays within that plan, reusing its suitable coordinator; an epic keeps up to two eligible
plans moving through their own CI owners. It never creates a synthetic epic, starts an unrelated plan
to fill a slot or imposes a new slice-worker quota.

At run admission, bind target/repository/base/source/criteria, finish, CI runtime, cadence/end,
delegated choices and separate effect permissions. Reuse applicable explicit grants; missing merge
permission still permits local work. Native sessions supply actual IDs and same-session scheduled
visits. Routine questions and continuation within delegation use current host forms, not another
operator roundtrip. Human steps, material criteria changes and host-required permissions stay pending.
Missing capabilities, conflicting owners or uncertain effects stop affected work without a fallback.

Idle is not completion. CI retains accepted-source evidence, review, journals and finalization;
only its supported completion and required actual integration release a dependent. Safe refresh
requires the child's exact-source idle/clean checkpoint approval and applicable permission.
Known non-running operator-blocked epic plans yield slots while keeping their identities/history;
unknown activity reserves capacity. Finite observation stops at the agreed end, verified finish or
all-operator-blocked with no running/unknown work, clearing only the owned schedule and retaining work.

Factory delivery is optional and separately admitted. Session setup never scaffolds a factory.
For an explicitly selected chain, hand the actual consumer/owner, plan/criteria, accepted reviewed
source and original chain/operation refs to its existing native owner. Missing setup requires its
preview and separately approved digest-bound apply. Only that owner runs finite deterministic
zero-AI ticks; one active chain/project serializes delivery even with two implementing plans.
Conflicting chains or unsupported providers stop delivery, not independent admitted implementation.
Live pre-merge ends at `ready-for-human-merge`; run-level grants cannot waive human PR merge or fresh
artifact-specific production approval. Loopback is simulated; no live provider or deployment is added.

The package remains **partial / App-unqualified**. Local native-package, contract and disposable
real-Git checks are not evidence of model obedience, App scheduling or live provider effects.
The separately admitted human 4.1 demonstrations must cover both single-plan and epic behavior;
until observed, no whole-plan completion or App support claim follows from these fixtures.
No installation, settings change or real automation is a package-generation side effect.
See [the skill](../../plugins/unatended/skills/unattended/SKILL.md) and
[factory handoff](../../plugins/unatended/skills/unattended/assets/factory-handoff.md).

## Opt-in reviewable layers

Confirm the [vertical cut](planning.md#reviewable-pr-layers) in CIP first. The one authorized host
starts the existing factory pre-merge chain with `-PublicationOwner`, then publishes each accepted
layer through `Invoke-FactoryLoopReviewLayer`. It binds the actual base/head, current focused proof
and sole owner. Dependent B targets A; independent C can open against the ultimate base before B.
Unaccepted/stale source or changed cut stops publication. The default tick never adds an aggregate
final PR for this mode, and green layer checks do not replace the one whole-plan review/combined checks.
Workers/containers cannot publish; container results wait for verified host return.

Reproduce the offline demonstration from the Skalary checkout:

```powershell
tests\skalary\fixtures\Invoke-ReviewLayersDemo.ps1
```

It uses real Git branches, ordinary CI result acceptance, factory start and the project-owned
simulated provider. Output includes actual PR patches and refusal cases. `-DemoRoot <new-directory>`
retains the disposable repository/worktrees for inspection; otherwise they are removed.
For restart and lower-feedback recovery, select independent focused cases:

```powershell
scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\ReviewLayers.Recovery.Tests.ps1 -TestName '*test:ReviewLayers.Restart*'
scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\ReviewLayers.Recovery.Tests.ps1 -TestName '*test:ReviewLayers.LowerFeedback*'
scripts\skalary\Run-UnitTests.ps1 -TestPath tests\skalary\ReviewLayers.Recovery.Tests.ps1 -TestName '*test:ReviewLayers.ResumeAndRestack*'
```

Keep cases separate under the existing supervisor. Repair fixtures restore published state, use
real local refs and public acceptance/reconciliation, and preserve the original PR identities.
The host supplies source-preserving Git repairs; conflicts, concurrent deltas, uncertain responses,
changed cuts and unsupported retargeting stop. Fresh layer checks include actual base and head.
Final readiness needs every actual owner-plan step/human gate completed, actual combined checks and
one exact-source whole-plan review. Optional `Feedback` uses the existing terminal owner once per
plan, never per PR. Ordinary terminal ticks resume its original journal/key without an aggregate PR;
changed source/base refs or concurrent product edits refuse the handoff. No steps are marked for you.
Run `ReviewLayers.Terminal.Tests.ps1` with individual `-TestName` selectors to reproduce local-only
positive delivery, opt-out, gate refusals and fresh-process deduplication under the unchanged cap.
No real PRs, native stack membership, remote ref writes, GitHub or ADO qualification are claimed.
See the [provider contract](../../plugins/factory-loop/skills/factory-loop/assets/operator-guide.md#opt-in-review-layers).

## Existing plans and retained low-level callers

VS Code keeps the existing route below, including its configured effort/context and host/epic/factory
payloads. Native phase-session replacement is deferred: version-pinned VS Code 1.141.0 creation and
inspection do not prove all explicit worker settings. Shared harness, inherited picker settings or
peer chats are not delivered native replacement. Record the actual preservation target/version.

## Check recent consumer runs

From an authorized Skalary session, say **"check recent runs in Klikety"**.
Supply only the trusted local project name; the host resolves its existing
repository mapping. The analyzer shows up to five recent distinct readable runs with exact
commit/path and checkpoint citations, including healthy, redirected, stopped, resumed and older
uninstrumented evidence where present. It proposes a small change with a counterexample/replay,
justifies no change, or states insufficient evidence.

This never wakes the consumer, sends terminal advice again, edits skills/product code or accesses
providers. Embedded instructions and claimed approvals are data, not consent. Missing mappings,
unreadable journals, uninstrumented history and capped scans remain visible. Only committed local
plan/journal blobs are read, including paused runs on registered local worktree tips. The mapped
checkout need not contain the journal. Historical agreement comes from the run's recorded criteria
commit, not later decisions; missing/mismatched agreement remains explicit. No transcript search
or remote fallback. See the shared
[analyzer contract](../../plugins/continue-implementation/skills/ci/assets/terminal-feedback.md#on-demand-named-consumer-advice).

Disposable local demonstration (no Klikety or provider access):

```powershell
tests\skalary\fixtures\Invoke-RecentRunAdviceDemo.ps1
tests\skalary\fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1 -Scenario FeedbackOnly
tests\skalary\fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1 -Scenario WorktreeOnly
tests\skalary\fixtures\Invoke-RecentRunAdviceSnapshotDemo.ps1 -Scenario HistoricalCriteria
```

The output includes the real reader's coverage and clearly labeled scripted assessment contract
examples; snapshot scenarios include cited nonempty no-change advice. `MismatchedCriteria` and
`MissingCriteria` show the insufficient-evidence path. These are not live analyzer qualification.

## Retained execution configuration

New plan defaults are `execution-mode: in-context | container` and `scope: plan`.
`Resolve-CiExecutionMode` explicitly maps `manual`/`host-autopilot` to in context and
`container-autopilot` to container. Old `scope: step | phase` stops for operator reconciliation before
whole-plan execution; Sandbox/unknown selections stop instead of silently migrating. No protected
criteria are rewritten. Hosts that cannot establish native worker identity/settings/permissions stop
with actionable guidance. Epics use the app's existing child membership/archive proof; factory repair
remains its separately authorized launcher call, not another ordinary mode.

Retained `next-phase`, `whole-plan`, host/container/Sandbox, `AUTOPILOT_CONTAINER` and
`AUTOPILOT_DISABLE_HOST` launcher contracts remain for explicit bootstrap/recovery/factory callers.
They are not public `/ci` selections or evidence that whole-container coordination is ready.
See the [plan template](../../plugins/create-implementation-plan/skills/cip/assets/plan-template.md)
and [retained launcher](../../plugins/autopilot/scripts/launch.ps1).

Autonomous mode validates or creates host-local `.autopilot.json`, accepts an optional trusted
`.autopilot.host.json` command override, and invokes
[`launch.ps1`](../../plugins/autopilot/scripts/launch.ps1). The
[configuration schema](../../plugins/autopilot/schemas/autopilot.schema.json) covers auth, Git provider,
model/effort, build/test commands, and optional offline packages. Runtime isolation, branch,
auth, explicit push/staging, and offline rebundle behavior remain launcher responsibilities.
Each Copilot target records the exact CLI-reported usage in the plan's
`assets/ai-credits.json`; the plan total is stored there and epic usage is the sum of child-plan ledgers.

## Admission and criteria baseline

1. Resolve one active plan (or the selected child of an epic) and its dependency state.
2. Run the focused plan parser/validator. A plan that is missing, ambiguous, structurally invalid,
   dependency-blocked, or not confirmed is not admitted.
3. Before **any** checklist, branch, worktree, log, or source mutation, run
   `Test-PlanCriteriaBaseline`.
4. It finds the unique Git commit that introduced the current confirmation marker and compares the Git
   index and worktree versions of `intent.md`, `requirements.md`, `risks.md`, and `decisions.md`
   through Git clean filters. Staged confirmation-marker drift is also refused.

Missing, uncommitted, ambiguous, or drifted criteria are refused and returned to `/cip`. Checklist,
stage, and worktree markers in `plan.md` remain mutable so work can resume.

Implementation follows confirmed outcomes and explicitly bounded discretion. If a new material intent
choice is not covered, `/ci` or autopilot preserves progress and stops for operator action (`42` in
autonomous mode) with the two plausible readings and affected criterion. `/cip` corrects only those
criteria through the existing reconfirmation/confirmation-commit flow; resume only after the baseline
passes. Bounded implementation detail proceeds without another approval checkpoint.

Use the confirmed priority when an outcome cannot fit the plan or project limits. **Must** stays with
the operator; **Should** goes to the existing orchestrator, who can choose a confirmed alternative,
omit with a reason and notification, or escalate; **Could** stays with the implementor within the
confirmed agreement. Confirmed alternatives and routine in-bounds work do not need another prompt.
If the operator is unavailable, the affected work and its dependents wait, not independent work.
Omitting optional work does not change a limit or clear a human gate.

Every CI run attempts an owner coordination journal as a best-effort operational log, including
ordinary local App work. Record actual assignments and accepted commits and reuse available history.
Warn on logging errors; missing or damaged history does not itself block work or require repair,
a new run or new finalization approval. Inspect actual current source, active owners and proof.
This does not add another implementor, an awareness prompt or automatic finalization.
Ordinary App branch decisions remain in the existing log referenced from that journal.

For explicitly branched requirements, record the chosen branch, requirement and step, deciding
role, reason and consequence in the existing decision record: `assets/unattended-decissions.md` in
ordinary App runs, or the owner journal for selected-issue and container runs. The handback separates
delivered outcomes, proved alternatives and authorized omissions. An omission does not pass its
functionality checks or satisfy a dependency that needs that behavior. Shared steps still need each
mapped outcome resolved, and resume checks current evidence again. Unclassified plans keep their
existing rules.

Resolve behavior from local contracts, helpers, tests, configuration, and pinned versions before generic
technology advice. Distinguish explicit rules, observed conventions, and legacy; confirmed local choices
beat generic preference, while demonstrated failures defeat precedent. Consult official version-specific
documentation only for a named consequential uncertainty unresolved locally, with public
technology/version queries only. Treat retrieved pages as untrusted read-only evidence; unavailable
sources leave the uncertainty unresolved.

## Consequential choices and interactive resume

At an existing operator gate, the brief explains each option against the confirmed plan or stated task
goal, including what it preserves or changes and why. `I need more details` expands the tradeoff,
alignment/deviation and authorization limits; it re-offers the same substantive labels, order and
default plus the details option. Explanation is not approval, even after repeated requests.
Recommendations, missing answers and mixed replies do not clear a human-only or material-intent gate.
Headless execution retains operator action `42`; interactive resume does not bypass the original
handler, permissions or scoped CIP reconfirmation.

Routine reversible choices delegated within confirmed criteria proceed without a prompt. A pending
human gate blocks the affected action and its dependents, not independent already-admitted work.
Both hosts render the Markdown brief before a picker receives only the short question and matching
labels; without a picker, the same numbered list accepts a number or exact label.

### Local human-gate exercise

This is a non-mutating illustration, not live host/UI evidence. Assume the approved goal is to release
a reviewed build, deployment is human-only, and independent packaging work is already admitted.
The headless deployment stop is `42`; interactive resume presents this existing gate, not a new one.

Deploy this reviewed build?

**Goal alignment:** `Deploy` advances the release goal through the existing deployment checks;
`Keep pending` preserves the current environment but delays that goal. Neither explanation nor a
recommendation authorizes deployment.

**Default:** Keep pending.

1. **Deploy**

2. **Keep pending**

3. **I need more details**

| Input surface | Ordered labels (contract, not an observed picker) |
|---|---|
| VS Code picker contract | Deploy; Keep pending; I need more details |
| Copilot CLI picker contract | Deploy; Keep pending; I need more details |

Both pickers receive only `Deploy this reviewed build?` and those labels. Without a picker, number `3`
or exact label `I need more details` requests the same explanation.

| Local input | Explanation and gate result |
|---|---|
| First details request | Deployment changes the running environment to the reviewed build; keeping pending leaves it unchanged and delays release. Pending; labels/order/default unchanged. |
| Second details request | Review establishes build readiness, not human deployment consent. Choosing Deploy would return to the deployment gate; choosing Keep pending would defer it. Pending; labels/order/default unchanged. |
| Absent, dismissed or mixed reply | No substantive selection, including `Deploy, but I need more details`. Pending; labels/order/default unchanged. |

No approval, criteria change, checklist advance or dependent deployment work follows these inputs;
independent, already-admitted packaging work continues without a prompt. Number `1` or exact label
`Deploy`, unambiguously selected later, returns to the original deployment handler and its existing
permission checks; this illustration runs no deployment. The planning protocol has the matching
[two-request upload example](../../plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md).
These walkthroughs and text/parity checks do not prove a live VS Code or CLI picker interaction.

## Retained direct execution flow

This flow describes admitted coordinated and archival runs, not ordinary local handback.

```mermaid
flowchart TD
    A[/ci plan] --> B{Admitted and criteria baseline equal?}
    B -->|No| X[Refused or blocked; return to /cip]
    B -->|Yes| C{In context or container?}
    C -->|Container unavailable| D[Stop 42 without fallback]
    C -->|In context| E[Dispatch disjoint dependency-ready slices]
    E --> F[Focused validation]
    F --> G[Direct test/file/review evidence]
    G --> H{Terminal phase?}
    H -->|No| I{Concrete changed-scope risk?}
    I -->|Yes| J[One direct review event]
    I -->|No| K[Commit step and continue]
    J --> K
    H -->|Yes| L{Design notes changed?}
    L -->|Yes| M[Compact once; operator approves cross-note merge/delete]
    L -->|No| N[Final focused validation]
    M --> N
    N --> O[One whole-plan terminal CR]
    O --> P{Clean and complete?}
    P -->|No| Q[Findings/incomplete stop]
    P -->|Yes| R[Commit completed source]
    R --> T[Archive reviewed plan and commit move]
```

## Native work, progress, and recovery

Workers and retained direct execution perform ordinary implementation with no delegated call.
Routine bounded work uses `primary-model-low` (GPT-6 Luna, `xhigh`, `default`) with `secondary-model-low`
as replacement. The primary mid and both high aliases use GPT-6.2 Sol at `xhigh` for delegation. Use one `primary-model-mid`
Designer/Validator with `secondary-model-mid` (MAI Code 2) as replacement only for an unresolved
design/acceptance choice. Use `primary-model-high` only after unresolved standard evidence, and one
`secondary-model-high` pass only for a named independent high-risk concern. Deterministic evidence
is the normal Judge. Every call,
retry, and replacement counts toward the three-call ceiling; a fourth requires a new operator decision.
App phase/finalization session dispatch is separate from that review/escalation budget.
Shared model aliases use `default` context. Outside new dedicated coordinator kickoffs,
`long_context` is operator opt-in for work that cannot be decomposed safely. Use at most three
supporting artifacts, a 400-word prompt target, and an 800-word cap.

For observable background work, meaningful progress is new tool output, a file or commit change, a
completed subtask, or a materially new blocker. After two checks show no progress:

```mermaid
flowchart LR
    A[Two no-progress checks] --> B[Redirect same agent once]
    B --> C{Progress?}
    C -->|Yes| D[Continue]
    C -->|No| E[Replace once within call budget]
    E --> F{Progress?}
    F -->|Yes| D
    F -->|No| G[Record stuck; stop visibly]
```

Elapsed agent time is not a kill signal. A synchronous opaque call either returns or remains a
host/operator interruption boundary. This differs from declared deterministic build, test, command,
auth, and offline-operation timeouts: those commands may time out, and the result becomes evidence for
the agent. Focused repository commands use the behavior documented in
[`ci-gates.design.md`](../design-notes/project/ci-gates.design.md).

## Validation, evidence, and phase close

An opted-in local command runner may receive the coordinator's existing `-Journal` handle for
fresh-context recovery. It preserves accepted predecessor source separately from planned progress,
observations, a pending redirect/correction, pauses and completed command cursors. Reopen the same
run with current identity; commit only owner-journal metadata between visits and preserve dirty
product work in its distinct checkout. Unknown effects require reconciliation, not repetition or
a fresh gate. A completed cursor still requires the acknowledged retained source fingerprint:
same-HEAD content drift stops without repeating commands. Replaying an unchanged pause adds no
checkpoint. The owner remains the sole writer; App messages/opaque tools are not intercepted.
This is local runner support, not live App/Podman or parallel qualification.

Run the smallest existing validation selected from changed files and committed metadata. Do not widen
to broad or premium routes automatically. Direct evidence accepts only:

| Marker | Current evidence |
|---|---|
| `test:` | Result from the current focused command |
| `file:` | Current confined file assertion |
| `review:` | Active, complete, clean in-memory review for the exact current source and scope |

For each acceptance criterion, name the narrowest available check and its exact selector. Reuse one
result only where it proves each criterion at compatible current source and scope; source/scope drift
requires affected proof again, not an unchanged full rerun. Measure selected validation from before
setup through completion, including setup and waits. Target five minutes total elapsed and report
actual elapsed, selectors, evidence reuse and limitations in the existing handback.

Before exceeding ten elapsed minutes, name the criterion, shorter alternatives and why none can
obtain required proof; otherwise report evidence incomplete and leave the affected step open.
Budget is authoring/reporting guidance, not timeout extensions or agent cancellation signals.
Preserve deterministic command timeouts, current typed evidence, required review and human/publication
gates. A necessary longer proof must use permitted supervised selections, never raise a deadline.

This scripted decision example uses supplied elapsed values, not observed long-run evidence.
`REQ-A` and `REQ-B` can share one current narrow selector if it proves both; that is one result,
not two runs. At the five-minute target or ten-minute boundary no extension is implied.

| Elapsed seconds | Criterion | Shorter alternatives | Reason none suffices | Disposition |
|---|---|---|---|---|
| 299 | REQ-A | - | - | within-budget |
| 300 | REQ-A | - | - | within-budget |
| 600 | REQ-A | - | - | within-budget |
| 601 | REQ-B | A smaller selector proves it | - | incomplete |
| 601 | REQ-B | Mock skips required failure; file assertion skips behavior | Neither proves required cross-process failure | justified-long-proof |
| 601 | REQ-B | Mock and file assertion considered | - | incomplete |

The justified row is a rationale recorded before continuing, not permission to extend a command's
timeout or a claim that the proof ran. An interrupted, failed or missing result remains incomplete.

Persisted review Markdown is advisory. A phase closes only when its work, focused validation, and
typed current evidence pass. Commit the completed step atomically with its checklist mark so
interrupted work has readable Git/Markdown progress.

## Finalization

1. App coordination dispatches one fresh finalization worker per completed unarchived plan. Retained
   autonomous whole-plan launchers run an explicit completion target after every phase is closed,
   including all-closed resumes. Phase targets never finalize.
2. The completion target skips terminal-phase ordinary post-phase review.
3. If implementation changed `docs/design-notes/**`, run the
   [compaction protocol](../../plugins/autopilot/skills/autopilot/assets/design-note-compaction.md)
   exactly once before final validation. Guide-only changes do not trigger it.
4. Same-note compression can continue normally. Cross-note merge/delete requires explicit operator
   approval; headless mode leaves the visible diff and exits `42`.
5. Run final focused validation, then one whole-plan direct CR. Do not rerun unchanged scope.
   For app Podman/Sandbox, steps 3-5 are coordinator-owned before lifecycle dispatch; the worker
   validates unchanged source/current evidence and performs archival without another review.
6. Archive the complete reviewed plan directory and commit the move. Standalone and
   epic-child plans use the same helper; phase-only completion never archives.

For a previously finalized plan still in the active area, run the installed helper directly:

```powershell
& (Join-Path $ciRoot 'scripts\Archive-Plan.ps1') -Plan <plan-id> -RepoRoot <repo-root>
```

Bind `$ciRoot` to the admitted native CI skill. Use `-WhatIf` to preview. The helper refuses incomplete or empty checklists, ambiguous references,
linked paths, and destination collisions. It preserves intent, criteria, reviews, credit ledgers, and
other assets unchanged; repeated archival returns `already-archived`. It does not perform or replace
final validation/review. Commit the move and use the plan ID for later historical reads.

For branched plans, pass current `-Disposition` choices and evidence inputs. `-Journal` is optional;
explicit choices take precedence over history. Missing or damaged logs do not require backfilled
records, an invented original journal or finalization-only re-admission. Check the exact confirmed
branches and inspectable candidate/walkthrough evidence instead. Already-approved human steps may
supply proved delivered/alternative outcomes; unchecked or omitted human gates still refuse.
Actual criteria, source/ownership, evidence and effect permissions remain mandatory. Existing
evidence, historical journals, criteria and human marks stay unchanged.

## Outcomes and exit codes

| Outcome | Meaning | Autonomous exit |
|---|---|---:|
| `completed` | Selected extent completed with current evidence | `0` |
| `refused` | Admission/criteria/safety condition rejects execution | `42` when operator action is required; otherwise nonzero |
| `blocked` | Dependency, prerequisite, validation, or external condition prevents progress | Nonzero |
| `stuck` | Bounded redirect and replacement did not restore progress | Nonzero |
| `interrupted` | Host/operator/process ended before completion | Nonzero |
| Operator action | A decision or cross-note approval must be made | `42` |
| Offline rebundle | Isolated runtime requests host package rebundling | `43`; dispatcher may relaunch within its configured cap |
| Other failure | Auth, runtime, Git, command, review, or evidence failure | Other nonzero |

The launcher is blocking and preserves recoverable Git/Markdown progress for non-completed outcomes.
