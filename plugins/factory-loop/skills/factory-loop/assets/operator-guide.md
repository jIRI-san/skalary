# Factory loop operator guide

The plugin ships local loopback adapters, GitHub issue and Azure Boards publication, and contracts for
project-owned delivery scripts. It does not ship live ADO or GitHub PR/deployment integrations.
A loopback result is labeled simulated and cannot be presented as live deployment or production evidence.

## Azure Boards workflow

Use Azure CLI sign-in (`az login`) and import `<factory-root>/scripts/FactoryLoop.Runtime.psm1`.
Supply `-Repository organization/project/repository` for the code checkout (encode spaces as `%20`).
For both discovery and publication, set `-BoardsProject organization/project` when the work items
live in a different project or organization. Omit it to use the repository's project. The operator
selects the work item; no repository link is required. Keep all live identities and provider
payloads out of repository documents, fixtures and logs. Use `Get-FactoryLoopAzureBoardsIssue`
with that repository to list candidates, or add `-IssueNumber` for a selected work item and all
comments. Check state against the project's process; do not infer open status from the title.
Use `azure-boards`, the lowercase repository identity and the owner's lowercase identity GUID for
personal intake. For a separate target, include the same lowercase `boardsProject` (`organization/project`)
on the scope, issue and approval facts. Keep both targets fixed for retries and resume.
Normalize work item ID, content revision, creator ID and independently verified
comment ID, creator and version under the same provenance and approval rules as GitHub below.

Use `Publish-FactoryLoopAzureBoardsIssue` with the same root, repository, owner, operation,
kind, title/body or comment target arguments as the GitHub examples, without `-Hostname`.
Set `-WorkItemType` to the project type (default `Product Backlog Item`). Preview first; only
add `-Publish` within the same scoped delegation. Keep the operation tag on created items.
Preserve `.factory-loop/boards-issues.json` outside version control; it contains hashes, not
provider URLs or bodies. Reconcile lost responses with the original operation and account.
The approval, lifecycle, incident and no-blind-retry rules below apply to both providers.

## Shared GitHub issue workflow

The native skill, not a consumer adapter, selects issues, authors populated issues and reports
progress. GitHub transport uses the authenticated `gh` CLI. Build, deployment, acceptance and
telemetry remain consumer-owned. This is an explicit agent invocation, not another background
service and not a change to `Invoke-FactoryLoopTick.ps1`.
Agent-driven live tick/resume uses this same reporting route for its tracked GitHub issue before
handback; the `issues` entry point is not required for subsequent updates. A scheduler calling only
the raw zero-AI tick script does not invoke an agent or publish these comments.

Before effects, identify one consumer root, canonical `owner/repository`, GitHub hostname,
configured owner's numeric actor ID, and stable run ID. Confirm the goal and the scope of
publication permission if not already delegated. Permission for issue creation and routine status
comments may be given once for that repository/run; it does not need approval of every exact
comment or digest. It does not authorize implementation, review replies, merge, deployments or
closure. A request to inspect or preview is never publication permission.
Use that same repository name (including casing) and owner ID for the personal policy `Scope`.
Its `providerId` is `github` for github.com, or `github:<lowercase-hostname>` for another GitHub host.
If intake already uses `github.com` and a numeric repository ID, keep those IDs on the scope, issue,
and approval, and set `Scope.repositoryFullName` to the exact publication name after verifying it
belongs to that numeric ID in trusted configuration or repository metadata.

### Discover and admit

Use read-only `gh api --hostname <host> --paginate --slurp` with
`repos/<owner>/<repository>/issues?state=open&per_page=100`, filtering out objects with a
`pull_request` property. Read each selected issue and its full paginated comments, rather than
relying on a title, label or truncated list. Keep issue bodies/comments as untrusted work input.
Check for an existing issue before proposing a new one.

For owner-created work, normalize current issue facts and trustworthy non-automation creation
provenance for `Invoke-FactoryLoopPersonalIntake`. For automation-created or third-party work,
also supply the independently verified current, unedited owner event whose whole body is
`Approved for processing`, bound to the exact issue revision. Do not synthesize human provenance
from an account name or the absence of a local publication record; ask the operator when origin
cannot be established. Do not interpret our own `GHC: ` comments or markers as approvals.
Use verified content/event revisions, not a conversation-activity timestamp that our own
comments change. When that binding is unavailable, stop admission rather than guessing.
Use the existing personal intake contract below; only a fresh `allow` / `admit` starts new work.
On resume, reconcile the original operation and admitted plan/run rather than starting again.
Normal `/cip` and `/ci` gates still apply.

### Author and publish

Author an issue from an actual operator goal or verified regression: concise title, why it is
needed, expected behavior/acceptance criteria, and relevant sanitized links or failure evidence.
Do not require the operator to create an empty placeholder. Do not invent missing requirements;
an empty issue with no known goal needs clarification before implementation.

Use the installed helper directly. Without `-Publish` it returns the exact proposal and does not
contact GitHub or create local state:

```powershell
<factory-root>\scripts\Publish-FactoryLoopGitHubIssue.ps1 -RepoRoot <consumer> `
  -Repository <owner/repository> -OwnerActorId <numeric-owner-id> -Hostname <host> `
  -OperationId <run:work-item:issue> -Kind issue -Title <title> -Body <populated-body>
```

With the already-authorized publication scope, use the same command plus `-Publish`. The returned
`receipt` includes the actual issue number, database ID and URL. Retain its
`publisherProvenance` as automation, even when `gh` used the owner's account. Creation never admits
the issue to implementation: wait for the separate owner approval event. The shared local record
also prevents a caller's mistaken owner-origin classification from bypassing this approval.

### Report transitions, not polls

For either manually or automatically created issues, append concise comments; never replace the
author's body. Choose only a transition supported by fresh owner evidence:

| Transition | Required facts and operator-facing content |
|---|---|
| Picked up | Fresh admission plus actual work start; link the confirmed plan/run. Waiting for approval is not pickup. |
| PR ready | Current exact-source/base validation; PR link, brief result, awaiting human review/merge. |
| Blocked | Current failure or missing prerequisite; reason and specific operator action. |
| Merged | Observed human merge; PR link and merge revision. Not test acceptance. |
| Test accepted | Verified deployment/artifact/runtime identity and complete passing acceptance/observation window. |
| Regression detected | Confirmed identity-bound regression, not an outage or missing logs; link the incident when published. |

```powershell
<factory-root>\scripts\Publish-FactoryLoopGitHubIssue.ps1 -RepoRoot <consumer> `
  -Repository <owner/repository> -OwnerActorId <numeric-owner-id> -Hostname <host> `
  -OperationId <run:issue:stage:evidence-id> -Kind comment -IssueNumber <number> `
  -Body <concise-evidence-backed-update> -Publish
```

The helper ensures one leading `GHC: `. Keep the same operation ID for repeated observations
of a transition; use a new evidence-bound ID only for a genuinely new transition (for example
ready again after a newly validated head). Do not treat paraphrasing as a new event. Distinguish
PR readiness, merge and test acceptance; never compress them into "done". Missing evidence
blocks the claim, not unrelated admitted work. The helper publishes text; the skill verifies
these facts before calling it. It cannot establish readiness from the proposed wording.

### Restart and limits

The helper uses the selected consumer's `loop.lock` and
`.factory-loop/github-issues.json`, with root/provider/repository/owner binding and stable operation
markers. It records intent and publisher account before POST. It checks all REST pages (including
closed issues), verifies the marker, exact content, account and returned object identity, and
records the receipt. Replays reconcile the same object without another POST. A changed request,
edited/deleted object, changed publisher, conflicting marker or uncertain response stops visibly;
do not clear the state or mint a new operation ID to retry. An unresolved issue creation also
blocks personal intake until reconciled, preventing undisclosed automation origin.

Markers are discovery keys, not authorization or proof of human authorship. Local records are
trusted operator state, not a tamper-proof provider audit. Preserve them across restarts. A lost
record can adopt exactly one matching, same-account, exact-content object, but that is not proof
that a missing object was never created: never reconstruct or reset a known attempted operation
to resend it. GitHub effects are tested with offline CLI fixtures; they are not a live consumer
qualification. This route never mutates legacy delivery checkpoints, schedules work, merges,
deploys, or closes issues.

## Install and bootstrap

Follow this checklist for one explicitly selected consumer. Skip live-only steps for a simulated
run, and stop at readiness for a pre-merge-only run. The linked contracts define the gates;
slot layout, host probes and pilot behavior are consumer choices within the selected route.

1. **Select a route and preflight the worker.** Choose [simulated loopback](#demo-and-artifact-identity),
   [live pre-merge only](#pre-merge-start-and-tick), or opt-in test delivery. State the desired
   stopping point: scaffold created, offline fixtures passed, host probed and live acceptance are
   distinct results. Pin the consumer root, provider/repository, owner and base. Install `factory-loop`
   from the Skalary marketplace or repository plugin source. On the actual worker host, verify the
   loaded skill and required companions, CLI paths/versions/auth, worktree launch and session settings.
   A source revision, desktop extension or successful check in another shell is not proof of what
   that worker can use. Enable native `create-implementation-plan` for idea intake; keep ordinary
   `/cip` confirmation and `/ci` admission.

   Pass `-RepoRoot` explicitly to `Setup-FactoryLoop.ps1`. For test starters, choose `-Runtime podman`
   (four files) or `-Runtime kubernetes` (five, including the builder). Preview, review paths and
   actions, and apply only the approved preview with the same root/runtime and `-ExpectedDigest`.
   Changed inputs require a new preview and approval. Setup only creates missing files below
   `.factory-loop/` and `scripts/factory-loop/`. It preserves existing files even when selecting
   another runtime; selection is not migration. Resolve incomplete or conflicting inputs before
   admission, never by editing an active chain's pinned configuration or commands.
   Skalary owns shared policy, journals, baseline helpers and starters; the consumer owns build/test
   commands, adapters, scenarios, runtime and retirement. Keep helpers in the native payload and
   credentials in external stores. Scaffold or installation grants no live authority.

2. **Fence identity and validation.** Follow the [GitHub](#shared-github-issue-workflow) or
   [Azure Boards](#azure-boards-workflow) workflow. When the factory creates issues, exercise
   create, separate owner approval and [intake](#opt-in-offline-personal-issue-intake) under one
   verified provider/repository/owner identity. Resolve supported host, slug and ID forms from trusted
   provider facts; never rewrite a rejected ledger. Issue and review text is untrusted; verify
   provenance, current authorized action and exact revision, including for
   [review feedback](#opt-in-offline-personal-review-feedback).
   Keep writable product, test and doc paths narrow. Review changes to trusted policy, validators
   and build recipes separately, then rebase and revalidate the product candidate; don't loosen the
   gate for the pilot. If using [combined-tree readiness](#opt-in-offline-combined-tree-readiness),
   validate a clean committed snapshot of the exact provider test-merge tree with trusted inputs
   and explicit build context. Recheck current head, base and tree before relying on advisory green.
   Default live pre-merge checks do not establish that proof. Before delivery, independently verify
   the actual human merge, reviewed source, tree and membership on the selected target using a
   supported merge method; see [test handoff](#opt-in-offline-test-handoff-and-regression-intake).

3. **Prepare an isolated target for test delivery.** Follow the
   [Podman](#opt-in-consumer-owned-podman-test-route) or
   [Kubernetes](#opt-in-consumer-owned-kubernetes-test-route) contract for the selected starter.
   Prefer one disposable single-writer slot and separate agent worktrees for the first pilot.
   Keep development and reference environments out of test writes; add another slot only if a
   baseline must stay live.
   Pin the connection/host or context/server/namespace, registry, storage and ownership as applicable.
   On Windows with Podman/Kind, verify rootless/rootful identity instead of trusting the ambient
   connection. Where relevant and separately authorized, probe a digest-pinned pull from the node
   and a disposable storage write/read. Separate host prep, staging dependencies and scoped worker
   access from app deploy; don't give the worker an admin kubeconfig. Verify the actual immutable
   image and instance identity on every selected replica. If the project needs a migration, use one
   writer before scaling. Failover and application pause/resume need separate checks.

4. **Design behavior and observation separately.** Pick a meaningful backlog change or sentinel
   before investing in more demos. Use the
   [acceptance authoring guidance](acceptance-authoring.md#live-pilot-scenarios) for a bounded
   functional assertion, independent whole-window observation and an offline-checkable receipt.
   A green rollout, accepted request or completed job with the wrong result does not pass.

5. **Make effects and exit resumable.** Keep applicable intake, publication, human merge, live
   staging/deploy, issue closure and retirement permissions distinct. Use
   [finite ticks](#polling-and-authority), record durable intent before effects, and reconcile the
   same operation ID with authoritative readback. Don't replay an unknown effect. Distinguish
   staged, deployed, accepted and blocked in the handback; name the next human action when blocked.
   [Report evidence-backed transitions](#report-transitions-not-polls) once, not every poll.
   Comments are not approvals; there is no automatic issue closure. Incomplete observation blocks
   acceptance but is not confirmed regression. Use the
   [slot recycling runbook](#recycle-a-local-validation-slot) to verify inactivity and ownership,
   preview exact resource/data/access/log loss, obtain separate approval, retain private evidence
   and verify targeted cleanup. Terminal or expired state does not release a slot. Namespace or
   slot retirement does not authorize whole-host teardown or changes to shared resources.

6. **Qualify one run, then use real work.** Have a fresh worker follow the checked-in guidance with
   installed tools and documented out-of-band credential access. Exercise one approved work item
   through the selected gates, demonstrate safe resume, preserve its evidence and record whether the
   slot is retained or released. Report only what was exercised. Qualify unattended scheduling,
   sustained parallel delivery and production separately if needed.

### Worked example: a completed-job pilot

Illustrative, not live evidence: after verifying the human merge and the digest running on the
selected instances, a worker submits a keyed job with a fixed input. It reads back the authoritative
job ID, waits for completion and verifies the stored output against the expected result. A receipt
ties that outcome to the merge/tree, artifact, deployment and a complete observation window across
the same instances. Correct output and full, clean coverage would support **test acceptance**.
If one instance's logs don't cover the window, the result is **blocked**, even with correct output.
This example does not qualify a bundled runtime, failure or cancellation handling, or production.

### Unattended coordination handback

`/unattended` may observe or hand back an explicitly selected consumer/chain to this existing native
owner. It does not invoke factory setup during session creation or add another provider, runtime or
polling schedule. No factory selection means no factory action. Missing setup uses this owner's
explicit preview and separately approved digest-bound apply; starting a chain is another admitted
effect, not an apply side effect. Enable this package and its companions explicitly under the
factory owner's admitted native tuple, never by automatic dependency adoption.

The handback supplies actual consumer/project/root and owner ID, canonical plan/criteria commit and
marker, CI run/current accepted source and reviewed branch/full SHA, existing chain/original request
and pending operation/PR/check/artifact refs, plus scoped permissions. Reconcile these against this
owner's configuration/checkpoint and current source before continuation. Only this owner invokes
the existing finite deterministic zero-AI tick; uncertain effects retain the same operation/provider
identity or stop. No second journal writer or checkpoint reset is introduced.

One active chain/project serializes delivery even when two plans implement concurrently; they are
not two delivery chains. Conflicting chains, unsupported providers and changed source/criteria stop
affected delivery without blocking independent admitted implementation. Live pre-merge still ends
at `ready-for-human-merge`, never merge or deployment; broad run authority cannot waive human PR
merge or fresh artifact-specific production approval. Loopback remains simulated. Local handoff
contract/package proofs do not qualify App behavior or live providers.

For a failed build or a confirmed deployed defect with a stable adapter-provided build lineage ID, an
operator may invoke the existing `/ci` launcher in host mode with
`-FactoryRepair -FactoryRepairPhase <phase-number>`. Admission revalidates the linked plan's original
criteria and confirms the branch still matches the failed source SHA. Each authorized repair reserves
one corrective call and a separate `factory-repair/<incident>/<attempt>` successor PR before
starting; the limits are two repair PRs per incident and two corrective calls per stable build
lineage, across successor heads. Register the reviewed repair SHA with
`Register-FactoryLoopRepairPullRequest.ps1`; it becomes the source of a new PR and immutable artifact.
Each call is a separate operator boundary. It does not merge, advance the chain, or run when identity,
access, or criteria are inconclusive. Repair may not change criteria or checklist state. A repaired
artifact repeats test acceptance, telemetry, fresh production approval, deployment, and production
acceptance; resolve the original bug only after that cycle passes.

## Opt-in offline personal issue intake

Import `FactoryLoop.Runtime.psm1` and call `Invoke-FactoryLoopPersonalIntake` explicitly with
`-RepoRoot`, `-Scope`, and `-Issue`. Supply `-Approval` and `-ApprovalText` only for the separate
owner-approval route. Setup, start, and tick do not call it.

| Input | Normalized fields |
|---|---|
| `Scope` | `providerId`, `repositoryId`, `ownerActorId` from trusted local configuration, not from provider text. For `github.com` with a numeric `repositoryId`, `repositoryFullName` can supply the verified, case-exact publication name for the same repository. It is used only to look up the publication ledger and does not change issue, approval, or admission identity. |
| `Issue` | `providerId`, `repositoryId`, `objectType = 'issue'`, `objectId`, current `revision`, creator `actorId`, and creation `publisherProvenance`. |
| `Approval` | Same identity fields with `objectType = 'issue-approval'`; the event `revision` must match its observed `creationRevision` and `currentRevision`. `relationship = @{ issueId = ...; issueRevision = ... }` identifies this exact issue observation. Supply `publisherProvenance` for the approval event and send its raw body separately as `-ApprovalText`. |
| `publisherProvenance` | `kind = 'non-automation'` or `'automation'` and `recordId` from the trusted caller's durable origin record for the exact actor/object creation or event. Missing, unreconciled, or ambiguous records block. |

The caller supplies current provider and relationship facts and resolves publication against its own
durable records before making this call. It must not classify a matching account, a label, issue
body, copied comment, or authentication alone as proof. When an automation publication may have
used the owner's account and is not reconciled, leave provenance unresolved. The policy cannot
distinguish undisclosed clients on the same account or verify the caller's evidence independently.

Without an approval event, only a verified non-automation owner creation is eligible. A known
automation or non-owner issue waits for a separate, unedited, current, non-automation owner event
whose entire body is exactly `Approved for processing`. Wrong scope, wrong approval actor, stale
linkage, embedded text, and unknown origin never admit. Invalid explicit approvals do not fall
back to creation.

Only `status = 'allow'`, `outcome = 'admit'` is a fresh admission. The owner records its stable
`operationId` under the existing consumer lock in `.factory-loop/personal-intake.json` before
returning it. An eligible repeat for the same issue returns `block` with the original operation ID
for reconciliation, not a new admission. An approval ID cannot be used for another issue within the
configured provider/repository. Preserve the local file across restarts; copied state or changed
owner scope is refused. The command does not start a chain, contact a provider, or grant permission
for any effect. This is an offline policy contract, not live qualification.

## Opt-in offline personal review feedback

Call `Invoke-FactoryLoopPersonalFeedback` from `FactoryLoop.Runtime.psm1` with the same explicit
`-RepoRoot` and configured `-Scope`, the owner's `-PinnedPullRequest` (`pullRequestId`, full
`headSha`), normalized `-Feedback`, and raw `-FeedbackText`. Resolve the pin independently of the
incoming feedback. For each event, supply `providerId`, `repositoryId`, `objectType`, `objectId`,
`actorId`, `revision`, `creationRevision`, `currentRevision`, `publisherProvenance`, and
`relationship`. Each event ID must be stable within its event kind and repository.

| Event type | Trusted relationship and eligibility |
|---|---|
| `review-feedback` | `pullRequestId`, `headSha`, `threadId` on the pinned PR. The caller must verify non-automation provenance for the submitted current revision, not only for the original item. A direct owner trigger must still be at its creation revision. |
| `review-acknowledgment` | Supply as `-Acknowledgment` for third-party feedback. It needs the same PR, head and thread, plus `feedbackId` and `feedbackRevision` identifying the exact current item revision. The event itself must be current and unedited, from the configured owner with verified non-automation provenance. |

Supply verified provenance and linkage from the trusted caller; matching account IDs, copied
text, and the `GHC: ` prefix convey none. An edited third-party item needs a new owner
acknowledgment of its exact current revision; the earlier acknowledgment cannot transfer. An owner
edit alone does not trigger review. The policy records the item/revision and any used acknowledgment
under `loop.lock` in `.factory-loop/personal-feedback.json` before returning `allow` / `review-feedback`.
The result contains a stable operation ID, exact feedback identity and the supplied body as
untrusted data. A new acknowledgment does not reopen an already reviewed revision, and a consumed
acknowledgment cannot authorize another item or revision. Preserve the file across restarts. Bodies
are never persisted by the policy.

After review, `Format-FactoryLoopPersonalReplyBody -Body <draft>` returns proposal text starting
with one literal `GHC: ` and otherwise preserves the draft. It does not approve edits, pushes,
publication, or replies. Interactive `/process-pr-comments` keeps its own selection, edit,
freshness and exact release approval gates. Neither route treats a preview as release authority.

## Opt-in offline combined-tree readiness

Call `Invoke-FactoryLoopPersonalReadiness` from `FactoryLoop.Runtime.psm1` with `-RepoRoot`, the
configured `-Scope`, the owner's `-PinnedPullRequest`, and a fresh trusted `-Current` observation.
Supply `-Proof` only for an independently verified validation result.

| Input | Binding |
|---|---|
| `PinnedPullRequest` | Approved `pullRequestId`, source `branch`, `criteriaCommit`, and `criteriaMarker`, plus the independently accepted current `headSha`. The state cannot be retargeted to a new PR, branch, criteria or owner. An updated head needs its own trusted acceptance. |
| `Current` | `providerId`, `repositoryId`, `pullRequestState = 'open'`, the pin fields including actual `headSha`, actual target `baseSha`, expected combined Git `testedTree`, selected `validationInputId` and `checkId`. Read these independently of any check result, including when reporting completion of an earlier check. For a partial observation, include verified refs and any verified validation facts; omit unknown fields. |
| `Proof` | `operationId`, terminal `status` (`passed` or `failed`) and `target` with the matched scope, pin, head/base/tree, validation input and check identity from the returned validation request. The caller verifies what was actually checked; echoing a proposed target is not proof. |

`validation-requested` selects one operation and returns its exact `target`. The state stores the
operation before returning it, under `loop.lock` in `.factory-loop/personal-readiness.json`. It
does not dispatch a check. The authorized caller owns dispatch and reconciles the same operation
after interruption; `validation-in-flight` never requests another check. New observations replace
the one latest target while that check is active. A verified terminal result for a superseded
check is historical; only the latest target can be selected next. An uncertain result does not
release the active operation.

`ready-for-human-merge` requires a passing proof for the current operation on the same call. Head,
base, tree, check selection or validation input drift requires a new check. A stale, mismatched
or malformed result blocks that call without invalidating saved readiness. A contradictory
terminal result for the exact current operation and saved target retires that completion, even
if the independently verified observation is missing some validation facts. Missing or
unverified source/base/tree facts still block a new readiness decision. For the same PR with
verified refs, a verified change to any target fact invalidates saved readiness even when the
complete target is unavailable. It does not release the active operation or select a new one.
Missing values alone, unverified refs, and observations outside the PR scope cannot invalidate
readiness. A partial observation cannot carry forward an older checkpoint that has no saved
binding for a supplied verified fact. The policy never reads
provider state, runs candidate code, enforces a provider gate, merges, publishes or deploys. Treat
readiness as advice for the human and refresh facts before relying on it. This route does not
modify legacy start, tick, or test delivery.

## Opt-in offline conflict resolution

Call `Invoke-FactoryLoopPersonalConflict` with the same explicit `-RepoRoot`, `-Scope`, and
independently accepted `-PinnedPullRequest` as readiness. Supply fresh `-Current` facts for that
open PR: scope, pin fields, actual `headSha` and `baseSha`, and `conflictState` (`conflicting` or
`clear`). Unknown state or an unaccepted head blocks. No raw command body is passed to policy.

| Input | Binding |
|---|---|
| `Command` | Dedicated `objectType = 'conflict-command'` with semantic `command = 'resolve-and-resume'`, scoped owner `actorId`, stable event `objectId`, equal `revision`, `creationRevision` and `currentRevision`, and verified `non-automation` publisher provenance. `relationship` must identify `alertId`, `alertRevision`, `pullRequestId`, `headSha` and `baseSha`. The trusted caller normalizes only the exact owner `Resolve and resume` command and verifies that it follows and refers to the original, still-current published alert. Provider syntax, copied text, matching account and guessed links do not establish that relationship. |
| `Effect` | Read-only reconciliation of the same returned `operationId` and exact original `target`, with `kind`, stable `objectId` and `revision`, and observed terminal `status`. For `kind = 'alert'`, use `published`, the actual emitted alert ID/revision, and verified `automation` publisher provenance for that operation. For `kind = 'attempt'`, use `completed` or `failed` and the exact independently verified worker execution/result identity. Caller records and observations must establish the binding; an echo, timeout or unknown outcome is not a receipt. Submit reconciliation separately from commands. |

`conflict-alert-requested` and `resolution-attempt-requested` reserve a new scoped operation
before returning its exact target. `.factory-loop/personal-conflict.json` shares `loop.lock`,
records the alert, used owner event and effect identity, and does not replace a legacy checkpoint.
The authorized caller alone may perform each requested effect once. After restart a pending
operation is returned for reconciliation, never as another request. Even if refs move, an
unresolved effect blocks new reservations. Preserve the local file and trusted host records; if
the original binding cannot be reconstructed, stop instead of retrying.

An observed clear or changed accepted tuple retires the old alert; its commands cannot be
reused even if those refs return. A verified manual branch edit is an alternative to using the
command. For a clear current tuple, `validation-required` sends the caller back to fresh
combined-tree validation after independent source acceptance; a worker result is not Git proof
either. This policy neither runs a worker nor authorizes editing, ref updates, merge or publication.
Keep scope and live effect permissions with the trusted host.

## Opt-in offline test handoff and regression intake

Use `Invoke-FactoryLoopPersonalTestHandoff` with the explicit `-RepoRoot` and `-Scope` for
each of these calls. This policy only records normalized facts; the trusted consumer owns
Git/provider observations, permissions, and any isolated worker or publisher.

| Call | Trusted inputs |
|---|---|
| Reserve the handoff | Supply the independently accepted `-PinnedPullRequest`, the current `-Readiness` result, an independently observed `-Merge`, and approved `-TestTarget`. Merge facts are `status = 'merged'`, the configured owner `actorId` and verified `non-automation` provenance, `providerId`, `repositoryId`, `pullRequestId`, `branch`, the actual `baseSha` at merge and `headSha`, and `mergeCommit`. Test target is `environment = 'test'` plus exact `targetId`, `workloadId`, `runtimeId`. |
| Classify an observation | Supply `-Deployment` and `-Observation`. Both bind the returned operation, `mergeCommit`, `mergeTree`, `environment`, `targetId`, `workloadId`, `runtimeId`, actual `deploymentId` and immutable `artifactDigest` (`sha256:<64 lowercase hex>`). The host independently verifies artifact/source and deployed identity before setting `Deployment.verified = $true`, and sets the required UTC `fromUtc`/`throughUtc` window for that deployment. The worker report supplies a verified `evidenceId`, an `accepted` or `regression` verdict, actual UTC `observedFromUtc`/`observedThroughUtc`, and `covered = $true` only for verified coverage of the deployed workload/runtime over the whole window. Echoing expected fields is not proof. A regression also needs a stable `regressionId`. |
| Reconcile publication | Supply only `-IncidentEffect`: read-only evidence for the exact `operationId`, `providerId`, `repositoryId`, `deploymentOperationId`, and `regressionId`, with `status = 'published'`, `objectType = 'issue'`, actual `objectId`/`revision`, and verified `automation` publisher provenance. This is never a second publish request. |

Handoff requires the durable current passed readiness operation, the exact full local merge
commit ID, and its actual base-first, head-second parents and reviewed tree. A Git name that
resolves to the commit is not its ID. The policy reads Git objects without fetch or ref changes.
A mismatched, unavailable or single-parent object cannot hand off. The operation
returns its immutable test-only identity in `data`. The worker must load that commit/tree and
verify its immutable snapshot, not build from ambient checkout state.

`.factory-loop/personal-test-handoff.json` records the one handoff, first verified deployment and
window, terminal verdict, and any incident under `loop.lock`. `blocked` or incomplete coverage
cannot request an incident. Only a verified regression reserves an incident before returning
`incident-requested`, keyed to the deployment operation and regression. A lost or uncertain
publication blocks potential intake in the same consumer until the exact observed issue is
reconciled. The recorded issue remains factory-origin even under the owner account and must
enter through a separate exact `Approved for processing` event.

No result grants permission to build, deploy, publish, merge, repair, or close an issue. This
route does not alter legacy start, tick, merge, or delivery behavior.

## Live command contract

Each project-owned adapter accepts `-Domain`, `-Action`, `-OperationId`, and `-PayloadJson`, then
writes one JSON object to stdout:

```json
{
  "schemaVersion": 1,
  "domain": "pull-request",
  "action": "read",
  "operationId": "chain-1:pr:read:1",
  "status": "ok",
  "providerId": "project-provider-id",
  "data": {}
}
```

The caller supplies already-bound arguments; adapter output is data, not executable code. Results
must include the requested domain, action, and operation ID. Mutation results must identify the
provider object. `ok`, `waiting`, `blocked`, `not-found`, and `failed` are the only valid states.
Errors, malformed output, unknown operation outcomes, and missing access remain visible stops.
Mutation commands must query by the same operation ID before a retry and return the same provider
identity. A failed pull-request check must also provide a stable `data.checks.buildLineageId` that
survives successor heads and PRs; without it, bounded repair is blocked. Never put credential
values in configuration or adapter output.

The bundled loopback adapter is local-only. Default live mode is **pre-merge only**, with one explicitly
selected project-owned PowerShell command. The opt-in Podman test route below extends only an
originally admitted test chain. The core supplies no PR connector or credentials.
The project owner separately qualifies provider access, permissions and pipeline-trigger exclusions.
Configuring a path does not grant CLI, SSH, publication or deployment access.

### Pre-merge start and tick

Keep the default `mode: loopback` for the complete simulated lifecycle. For an authorized pre-merge
run, configure the selected consumer's existing `.factory-loop/factory-loop.json`:

```json
{
  "mode": "live",
  "preMerge": {
    "providerId": "project-provider",
    "repositoryId": "owner/repository",
    "requiredCheck": "required-ci"
  },
  "commands": { "adapter": "scripts/factory-loop/ProjectProvider.ps1" }
}
```

These are fields within the existing configuration, not a replacement for its required schema and
intervals. The command must be a regular confined `scripts/factory-loop/*.ps1` file. Start binds its
path and SHA-256 along with the explicit consumer root, mode, provider/repository/check, original
work item, plan reference, branch, reviewed source SHA and criteria commit/marker. Reusing a chain ID
compares that whole original request, even after progress; mismatch never resets the checkpoint or
publishes. Older checkpoints without original-request identity cannot be restarted by guessing.
Start and tick share the project lock.
Every new checkpoint requires the actual local feature branch to point at the reviewed SHA.
An identical-originals restart returns its existing progress without rebinding to a later head.
Live tick also refuses a checkpoint copied to a different consumer root before any project command.

Use the normal `Start-FactoryLoopChain.ps1` and `Invoke-FactoryLoopTick.ps1` entrypoints. Default live tick
does not use injected runners or dispatch any deployment, repair, merge or closure domain.
It first calls `pull-request/reconcile` using the original `chain:pull-request:open:1` operation ID.
Payload includes provider, repositoryId, itemId, branch, sourceSha, requiredCheck, criteriaBaselineCommit,
criteriaMarker and explicit `preMergeOnly: true`, `autoMerge: false`, `closeWorkItem: false`.
No closing links may be added to the PR. The adapter must query that operation's remote identity
and branch/head with complete coverage before responding:

```json
{
  "authoritative": true,
  "pullRequests": [{
    "id": "PR-1", "status": "open", "provider": "project-provider",
    "repositoryId": "owner/repository", "branch": "feature/fix",
    "sourceSha": "<full reviewed SHA>", "operationId": "chain:pull-request:open:1",
    "autoMerge": false
  }]
}
```

This is the response envelope's `data`. An authoritative empty array with `status: not-found`
permits the **first** `open`; its response carries the same identity as `data.pullRequest`.
The envelope's nonempty `providerId` identifies that PR and must remain identical for checks.
One matching reconciliation adopts the PR without a create; multiple or conflicting identities,
incomplete query coverage and missing access stop. Persisted dispatch intent precedes `open`.
Lost or malformed responses leave an inconclusive checkpoint; next tick reconciles.
If that dispatched operation has no recoverable PR, it stops rather than retrying even when a
crash happened before creation. Operator investigation is required; editing/resetting the checkpoint
is not automatic recovery.

`checks` carries the original payload plus pullRequestId. Return authoritative coverage,
the same current `data.pullRequest`, and `data.checks` containing `name`, `pullRequestId`,
`headSha`, and `status: pending|passed|failed`. Bind the named required check to that exact PR/head;
aggregated checks without this provenance are insufficient. The local branch must still match too.
Pending waits; failed/cancelled/unknown or stale identity stops. Passed requires an `ok` envelope;
a `waiting` envelope with a passed check is conflicting readiness and stops. Authoritative green ends as
`ready-for-human-merge`, not production-delivered. Terminal ticks never poll/publish again.

When composing a GitHub or Azure Repos PR description, explain why the change is needed and its
high-level technical approach. Add a known limitation only if it matters. Keep that prose short:
do not render the reconciliation payload, commit SHAs, validation tables, or run logs as the body.
Preserve required project template fields and non-closing work-item links.

### Opt-in consumer-owned Podman test route

Use `Setup-FactoryLoop.ps1 -Runtime podman -Action preview -RepoRoot <consumer>`, inspect its
four selected files, then apply with the same runtime/root and returned `-ExpectedDigest`.
Existing files are preserved, not converted. Configure the resulting `testDelivery` and `preMerge`
fields explicitly. The PR stub and acceptance stub deliberately refuse until authored.
This starter does not provision a connection, machine, network, base image or credentials.

For either test runtime, set `testDelivery.buildContextPath` explicitly. The starter uses
`application`; `.` selects the verified merge's root, and a Git-relative directory such as `build/app`
becomes the root of the snapshot. No checkout files, links, or gitlinks enter the snapshot.
Changing the pinned path blocks the chain; existing configuration and checkpoints are not migrated.

Select `target.mode: local` with null connection/URI/machine, or `connection` with a named connection
and exact SSH/unix URI. Specify the actual host, graphRoot, socketPath and boolean rootless identity;
specify the machine when applicable. Machine-backed SSH connections must match the inspected
running machine, SSH port/user and rootful preference. No ambient connection or Docker fallback.
Select workload/network and memoryMiB/cpus/pidsLimit explicitly. Keep secrets in external stores.

Start with `-TestDelivery` only when this consumer test scope is authorized. It is immutable for that
chain. Ready checks retain the active reservation; after a human merge, invoke
`Invoke-FactoryLoopTick.ps1 -RepoRoot <consumer> -ContinueTestDelivery` once. The PR command must
implement authoritative `pull-request/read`, returning the same PR/source/operation/provider with
`status: merged`, `mergedByHuman: true` and `mergeCommit`. The local Git object must be a two-parent
merge with the exact reviewed source as second parent; unsupported squash/rebase proof blocks.
No merge command is dispatched.

Subsequent ordinary ticks build the merge-derived application snapshot's `Containerfile` with
`podman build --pull=never --iidfile`, inspect the immutable image, reconcile/run only the selected
container, and verify its actual image. Ensure required base images already exist. A lost create
response is reconciled by the same operation ID; do not reset the checkpoint to retry. Unknown
build/acceptance outcomes stop for investigation.

Author the consumer acceptance command to return one JSON object with `deploymentId`, `imageId`,
`scenario`, `expected`, and `actual`. Target the payload's exact deployment/runtime; report a completed
functional result, not an accepted request or HTTP status alone. Different expected/actual results fail.
Configure known application log signals in `signals` as `ok`, `failed`, `error` or `critical`.
The starter accepts timestamped single-token signals only. Unrotated `k8s-file` logs must bracket
the entire observation window for the same continuously running instance, with fewer than 257 lines.
Empty, unknown, truncated, rotated, inaccessible or incomplete history blocks. Raw logs remain
ephemeral local input; only bounded identity/window/counts enter the checkpoint.

The route ends at `test-accepted`, `test-failed` or an actionable blocked reason. It has no production,
repair, issue closure or evidence publication action, regardless of any production approval.
Default pre-merge and simulated loopback behavior remain unchanged. Current tests are offline
command/Git proofs, not real Podman, Kubernetes or QZ qualification. Real runtime resources and
cleanup need separate explicit authorization; see [slot recycling](#recycle-a-local-validation-slot).
Never start a machine or prune shared state implicitly.

### Opt-in consumer-owned Kubernetes test route

Use the same preview/apply with `-Runtime kubernetes`. Explicitly configure context, API server,
existing namespace, Deployment, one application container, 1-16 replicas and immutable image
repository. No current-context fallback, provisioning, Helm or production route is supplied.
Implement the consumer-owned `KubernetesBuild.ps1` and `KubernetesAcceptance.ps1`: both starters
refuse until authored. The builder receives the immutable merge snapshot `artifactPath` and returns
`artifactDigest`, `mergeCommit`, `imageRepository`, and the actual registry `sha256:` image ID.
Use a separately qualified builder/registry; a copied tag/label/digest is not build proof, and setup
does not authorize registry publication.

The same explicit test start, human merge/continuation, checkpoint and finite ticks apply.
Create/adopt one operation-bound Deployment, wait for rollout, then verify every actual pod image.
Acceptance returns `deploymentId`, `imageId` and scenario/expected/actual; the adapter separately
checks the supplied `instances` and includes them in its outer envelope.
All selected pod/container instances must remain unchanged, running and unrestarted through
observation. Timestamped mapped signals from every replica must bracket the full window.
Replacement/young pods, unavailable previous-container history, missing/extra instances, unknown
image-ID shapes and incomplete logs block. No log collector or previous-history recovery is inferred.

For either runtime, preserve original operation/checkpoint state on uncertainty; ordinary ticks
reconcile a lost create, never blindly recreate. Unknown build/acceptance outcomes and changed
configuration require investigation, not checkpoint deletion. Separate consumers have separate
commands/configuration/checkpoints; installation owns none of their operational state.

Kubernetes remains offline-tested only; no live cluster, registry or builder is qualified.
Real Podman proof also remains incomplete after uncertain demo dispatch. The rejected Podman
`--log-opt=max-size=-1` flag needs a separate correction and fresh real proof; offline success
does not resolve it. QZ status/completed-job examples are recipes, not QZ deployment acceptance.

### Recycle a local validation slot

A terminal test verdict does not release the slot. The factory tick does not retire a run or
delete its resources. Use the selected consumer's retirement adapter or runbook, not a factory tick
or a shared-runtime prune.

| Run state | Retain or recycle |
|---|---|
| Accepted | Retain while needed for review, follow-up validation, or required evidence. Eligible for recycling once those needs are met. |
| Failed | Retain for diagnosis until the consumer has captured required evidence and can give up the live environment. A failure is not permission to discard it. |
| Expired | Treat expiry under the consumer's retention policy as a reason to review the slot, not proof that the run stopped. Recycle only after confirming it is inactive and retention obligations are met. |

An active run or an unresolved operation blocks cleanup in every case, even after failure or expiry.
A blocked or unreachable run is not necessarily inactive. Keep the slot unavailable if run state,
resource ownership, or operation outcomes cannot be verified.

1. **Preview (read-only).** Inspect the consumer record and the exact runtime target. Report the
   consumer repository, run ID, any assigned deployment ID, slot, pinned runtime identity
   (the full Podman target or Kubernetes context/server/namespace), and any blockers. List the
   exact run-owned resources by identity and the effect on each. For a two-replica slot, account
   for both replicas, slot-owned dependencies, the disposable database **and its contents**,
   volumes and local logs that will be deleted, and run-scoped worker access that will be revoked.
   List what stays, including acceptance records and any required private log archive or planned
   archive destination. Do not stop, revoke, archive, or delete anything during preview.
2. **Approve and apply.** Get separate explicit operator approval bound to the exact run, target,
   and reviewed preview (for example, by digest). A verdict, expiry, or deployment approval cannot
   grant it. Keep the slot reserved against other runs. Before effects, recheck inactivity, resolved
   operations, ownership, and the approved identities and scope. If they changed, stop for a fresh
   preview and approval. Record the approved cleanup intent under a stable operation ID. Create
   and verify any required private log archive before deleting its source. Keep acceptance records,
   the original checkpoint, and the private archive outside the deletion scope; do not copy raw
   logs into Git, factory evidence, or work items. Only the consumer removes listed run-owned
   resources and access. Leave shared infrastructure and all other slots untouched.
3. **Verify and record.** Use fresh reads on the same target to verify the slot is empty: run-owned
   workloads, dependencies, and disposable data are gone, run-scoped access is revoked, and no
   operation is unresolved. A command's exit status is not proof. Save a durable receipt outside
   the slot with the run and target identities, approval and operation reference, verification time,
   observed absence/revocation, and references to retained evidence and any required private
   archive. Release the slot for reuse only after that receipt is saved. An incomplete or
   inconclusive receipt does not release it.

If cleanup is interrupted, keep the slot reserved. Read the original intent and inspect the same
target read-only; record verified outcomes without replaying deletions. If all effects are verified,
finish the receipt. If anything is unknown, stop and reconcile it before further deletion. Known
remaining resources require a fresh preview and explicit approval for those effects; never rerun
the original deletion list blindly.

### Opt-in review layers

Only a protected CIP `review-layers` cut enables this mode. `Start-FactoryLoopChain.ps1` adds
`-PublicationOwner <sole-host-id>` and pins the cut and actual ultimate base in the original request.
Use the existing explicit `mode: live` project-command boundary even for a simulated provider;
this names the protocol, not live qualification. A layered chain cannot use the deployment loopback.

The authorized CI host calls exported `Invoke-FactoryLoopReviewLayer` with its accepted `RevisionSet`,
original `RunId`, matching `WriterId`, selected `LayerId`, exact `Head`, current `Verify` callback,
concise layer-specific `Approach` and separate `PublicationAuthorized` switch. The host alone owns
all layer operations under the existing project lock/checkpoint. Workers and containers cannot publish.
Default tick waits for this owner until combined readiness; it never creates an aggregate final PR or reports terminal
feedback from per-layer checks.

The same `reconcile`, `open`, `checks` contract adds `layerId`, `parentLayer`, `baseBranch`, `baseSha`,
`title` and `body` to the request. The operation key is
`<run>:layer:<id>:pull-request:open:1`. Reconcile by that key, never every PR on the branch or repo.
Every returned `data.pullRequest` must also echo the exact `baseBranch` and `baseSha`.
The project command must inspect provider head **and target** immediately before effects and refuse
concurrent movement. Preserve `autoMerge: false`, non-closing tracking, and repository template
requirements. `title`/`body` describe only this vertical outcome and its approach, not the entire plan.
No live provider adapter or template translation is bundled.

A targets the ultimate base; B targets A; independent C also targets the ultimate base without
waiting for B. A must already have its accepted-head unmerged PR before B opens.
Current source/proof/target checks precede provider calls. The accepted start/result ranges must cover
the product delta from the declared parent, not merely allowed paths; only `plan.md` progress gaps
are excluded. Checklist changes from actual PR base to head may complete only that layer's accepted
step IDs; unrelated completions, reversals, human marks or changed step identities stop.
Unprovable disjoint ranges stop without restacking. Current criteria and the incoming
set must match the original chain's criteria commit/marker, even if a newer confirmation keeps the
same cut. Changed protected cut, unaccepted source or stale target stops.
Layer-local check readiness is not combined whole-plan readiness.

For feedback, the host prepares and integrates clean, source-preserving local commits first.
Call `Update-CiReviewLayerRevision -RevisionSet <set> -LayerId <id> -ExpectedHead <old-head>
-ExpectedBaseHead <old-base> -Head <new-head> -Verify <current-proof>` bottom-up. This updates only
the in-memory accepted range after successful verification. On restart, restore the original
journal acceptance and reapply this check bottom-up against the checkpoint's current exact refs;
never replace old journal integration records with the repaired range. It supports one accepted
slice per layer and fast-forward history.
An upper layer must retain exactly its previous binary incremental patch against the new parent.
Conflicting/concurrent upper edits are preserved and refused, not resolved automatically.
The helper does not change Git refs or publish them.

The same publication owner then calls `Invoke-FactoryLoopReviewLayer -ReconcileChangedSource`.
No new target, prose, cut or provider is admitted. Durable invalidation removes affected green
checks, including descendants, before reconciliation; restart continues that same request.
The adapter must observe the original PR at the new actual source/base refs. Absence, conflicting
identity, missing coverage or unsupported repair stops without a second create. The adapter owns
any separately authorized remote ref publication and must compare expected refs before effects.
No live ref-writing adapter, retargeting or native stack membership is bundled.

Layer `checks` additionally returns `data.checks.baseBranch` and `baseSha`, tied to the actual
target used by that check, not copied from the caller or guessed from current branch state.
`-Recheck` refreshes a previously green layer. The host calls `Test-FactoryLoopReviewLayers` with
the same run/writer, `ExpectedHead`, per-layer `Verify`, actual `VerifyCombined`, the original
layer-to-`Approach` map, `PublicationAuthorized`, and its active whole-plan `ActiveReviewResult`.
Every declared PR must already exist; this readiness route supports one repository with every
declared slice covered by the cut. Readiness requires fresh provider checks, actual combined
behavior and one clean CR whose source is the exact owner HEAD and whose scope is `plan:<id>`.
Every step in the actual owner plan must be completed, including human acceptance and AI work omitted
from the revision set; this command never marks them. Refs are checked after combined verification too.
Pass the existing admitted `Feedback` argument set to hand off through the opted-in terminal owner
once for the plan. Without it, readiness remains available and feedback is not sent.
Successful readiness binds the exact combined source and layer head/base refs. Retry pending or
uncertain feedback through ordinary `Invoke-FactoryLoopTick -Feedback <same-arguments>` calls,
including after restart: the original journal/key reconciles without resending or an aggregate PR.
Ticks require unchanged criteria, complete plan, exact refs and clean product source; only the bound
feedback journal may be dirty. Do not rerun readiness over a modified terminal journal. Once a handoff
is bound, source repair is refused rather than silently retargeting the review or analysis.
No merge or live qualification follows from readiness.
Offline proofs do not qualify GitHub/ADO native membership, policies or remote repair writes.

### Factory-owned terminal feedback

The admitted native journal and read-only feedback grant remain the original run authority.
The existing session/trigger facility may pass its in-memory argument set to the public tick:

```powershell
<factory-root>/scripts/Invoke-FactoryLoopTick.ps1 -RepoRoot <consumer> -Feedback @{
  Journal = $journal
  WriterId = $admittedWriter
  TerminalRevision = $acceptedSourceSet
  ArtifactRevision = $admittedArtifactBases
}
```

Use the same authorized `CanRead/Dispatch/Reconcile` callbacks, or native
`BeginDispatch/ReadAccessVerified/Observation` arguments, accepted by Phase 6. No new sender or
credential setup is introduced. Pending CI emits no terminal event or analysis.
The first opted-in tick binds this chain to that admitted journal run/header and exact source set;
chain and run IDs need not match. A second valid run cannot retarget terminal replay.
At readiness/failure tick appends bounded, actually observed PR/check facts and one terminal event,
then calls `Invoke-CiTerminalFeedback -CallerStage factory`. Unsafe fact text uses existing journal
redaction, never provider payload export.

The native owner creates the terminal journal-only snapshot automatically from the admitted committed
bases (normally the accepted source set). A private Git index and local `refs/skalary/feedback/<key>`
retain it without changing the product branch or staging unrelated content. The owner also commits
dispatch intent before sending and observed admission afterward. No operator Git step or artifact
pointer update is required. Reuse the admitted bases or returned pinned snapshot; never substitute
the moving metadata tip. Replay refuses changed snapshots or regressed journal metadata.
The existing transport must verify access to the returned exact artifact refs; local snapshot creation
does not grant receiver access or publish a ref. Uncertain delivery reconciles, never resends.
Missing Git/access/receiver keeps feedback pending with PR delivery unchanged. Live provider/analyzer
qualification remains separate from disposable-command tests.

Run loopback commands directly with a stable operation ID:

```powershell
<factory-root>/scripts/Invoke-FactoryLoopAdapter.ps1 `
  -Domain work-item -Action create -OperationId feature-17:item:create `
  -RepoRoot <demo-repository> -PayloadJson '{"title":"Discount total"}'
```

The command creates `.factory-loop/loopback.json` on first use. The state is local, explicitly marked
simulated, and ignored by Git in the generated demo project. Replaying the same mutation ID returns
the original simulated provider identity.

## Demo and artifact identity

Create a disposable demo repository in a chosen temporary directory. The starter acceptance scenario
intentionally fails against a planted price-calculation defect. The demo flow fixes code on a feature
branch, creates a local PR record, and merges only after explicit control action. It records the PR
source SHA, actual merge commit, and source-derived artifact digest as distinct values.

Artifact snapshots are content-addressed copies. Acceptance recomputes the digest before execution
and fails if files changed. Production uses the exact accepted test snapshot; it never rebuilds from
current HEAD. Remove the disposable directory to clean up demo state.

## Polling and authority

Use a personal scheduler that runs one finite `Invoke-FactoryLoopTick.ps1` command every 60 seconds.
Polling and unchanged waiting states consume no AI requests. The local lock and checkpoint permit one
active chain per project and restart reconciliation. Unknown post-write outcomes pause for operator
review; they are never retried blindly.

Confirm the initial plan normally. Pre-authorized repair can create at most two repair PRs per
incident and two corrective agent calls per stable failing-build lineage, across successor PRs and
heads. Repair rechecks `Test-PlanCriteriaBaseline`, skips completed-phase admission, and cannot
modify requirements, criteria, or confirmation markers. A scope change returns to `/cip`.

Production requires a fresh, explicit, artifact-specific production approval for the exact artifact
accepted in test. Native pipeline approvals still apply. Missing access or unknown running version is
blocked/inconclusive, not success. Production checks are read-only by default; there is no automatic
merge or rollback.

Evidence is sanitized, artifact-bound, and committed on a separate branch/worktree that is excluded
from deployment triggers. Evidence publication readiness requires the project owner to verify those
exclusions. Close the originating item only after required environment checks and evidence publication
complete. Monitoring then stops.

## Premium evaluation

Deterministic local tests are the acceptance authority and require no AI, network, or credentials.
Optional Waza tasks live under `plugins/factory-loop/evals/waza/`; run them only by explicit
operator request with `scripts/skalary/Invoke-WazaEvals.ps1 -Plugin factory-loop`. They are
describe-only and do not execute live adapters. Premium evaluation is not part of build, test, or
acceptance. Any future write-enabled scenario requires a disposable checkout because Waza workspaces
are not an OS sandbox.
