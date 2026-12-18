# Whole-container owner

This route replaces host-only terminal review **only for `ci-plan`**. Retained app phase,
isolated lifecycle, epic and repair calls keep their contracts. Do not invoke `/ci` recursively.
Read `/tmp/ci-state/ci-run.json`: the original portable declaration, mapped repository roots,
exact native/image identity, declared `Capabilities` and blocking invocation ID. Ordinarily it
supplies no publisher, deployment or Git credentials. The explicitly host-admitted QZ issue 3 /
`d1ead9` pilot instead shares the existing token's code, PR and workflow writes across all
operator-owned repositories. Direct status/deployment rights are unqualified; workflow writes
could cause downstream effects. Siblings and consumer tests are mutually trusted, not sandboxed
from each other or the token. This pilot authorizes hosted inference, tools and local plan work
only. No remote Git/API write, workflow dispatch or deployment is authorized; the host remains
the only publisher/reporter at its separate gate. Do not describe this rule as a GitHub denial.

Import installed `CiContainer.psm1`, `CiCoordination.psm1`, `CoordinationJournal.psm1` and
`DirectWorkflow.psm1` from `<ci-root>/scripts`. Repeat the criteria baseline before mutations.
Use the host-declared revision set with its mapped repository roots and original bases.
Native preparation already checked the runtime, criteria and source and recorded current environment
observations separately from the original declaration. Do not rediscover identity by inventorying
process environments, package caches or host transport/control paths.
Reconcile outstanding assignments before dispatch; do not reconstruct accepted results from
conversation or duplicate a completed slice.
An explicitly opted-in local `Invoke-CiIntentRunner.ps1 -Journal <owner-handle>` can retain its
controlled batch cursor, proof observations and interventions through this same journal. Only its
owner writes; delegates do not receive journal authority. Resume from actual accepted sources and
the retained checkpoint, never a fresh gate that clears a redirect/pause. Preserve unknown command
effects and return `42` rather than repeating them. This local helper proof does not qualify live
Podman interception, restore a lost terminal review or change container/host resume admission.

Retain consequential follow-ups in that existing owner journal: name criterion/step, observed basis,
decision or open action, owning gate and consequence in bounded `Reason`/existing references.
When the event has no matching structured record, put only the missing bounded context in the
existing plan capture/handoff; never add a journal/schema or copy a transcript. Confine and
secret-screen it. Delegates return context to the owner, not journal writes.
For an infeasible approach record the attempt, concrete failed constraint/check, affected step and
dependency IDs, accepted versus recoverable-only refs and what remains usable. A substitute requires
demonstrated alignment with confirmed outcome, acceptance, caller promise and delegated scope,
then current `Test-CiSliceResult`/combined evidence through the same owner acceptance.
Missing alignment or a changed promise leaves affected work and dependents open, preserves
recoverable work unaccepted, and returns the existing operator-action `42` and scoped CIP
reconfirmation. Independent admitted work may still pass its own proof. Keep the qualified resume
and Git baseline checks below; no synthetic recovery, weaker acceptance or alternate resume path.

Apply [confirmed agreement decisions](./coordinated-routes.md#confirmed-agreement-decisions) before treating a tradeoff as changed
intent. This existing container orchestrator owns Should decisions; Must stays operator-owned and
Could implementor-owned within the agreement. Confirmed alternatives need no repeat prompt.
Delegates report Should choices to this owner, never write the journal or assume its authority.
Record authorized omissions with reason and operator notification through the existing capture
path; do not turn them into passing evidence or accepted slices. An unavailable operator leaves
affected work/dependents blocked while independent admitted work may continue. No omission changes
an explicit limit, bypasses a human gate or invalidates a Must; qualified resume remains required.

Native startup commits the initial owner journal before the first CLI turn. With the modules
above imported, reopen it (also on an admitted resume) rather than creating a second journal:

```powershell
$inputRun = Get-Content /tmp/ci-state/ci-run.json -Raw | ConvertFrom-Json
$decl = $inputRun.Declaration
$set = $decl.RevisionSet
$feedback = if ($decl.PSObject.Properties['Feedback']) { $decl.Feedback }
$run = Open-CiContainerRun -RevisionSet $set -RunId $decl.RunId -WriterId $decl.WriterId `
    -Identity $decl.Identity -RequestedScope $decl.Scope -JournalFinalization:$decl.JournalFinalization `
    -HostApprovalCommit $inputRun.HostApprovalCommit -Feedback $feedback -Resume -DeclarationOnly
Restore-CiJournalAcceptance $run.Journal | Out-Null
Get-CiReadySlice $set
```

Reuse the host-admitted once-per-run environment awareness in the original journal. Missing
awareness returns to the admission owner; do not prompt inside the worker or infer acceptance.
Keep the original `JournalFinalization = true` and feedback grant unchanged. Read confirmed
criteria and caller scenarios. `Get-CiReadySlice` selects disjoint
dependency-ready work across phases. Use native CLI task delegation in distinct Git worktrees
under `/home/autopilot/ci-workers`, outside the integration checkout and temporary storage. Give
each implementation delegate its absolute checkout path; never use app sessions or nested Podman. At most two implementation delegates
plus the sole terminal review (three calls including retries); default to direct parent work.
Name worker branches `skalary-ci-<run-id>-<slice-id>`; only the declared integration branch and
this run's `refs/heads/skalary-ci-<run-id>-*`/`refs/skalary/ci/<run-id>/` refs may cross back.
Each delegate receives exactly its declared ready slice, full current head, native tuple, paths,
checks and no integration, human, publication or finalization authority. Integrate serially with
`Test-CiSliceResult`/`Add-CiJournalIntegration`, revalidating current interfaces and combined
evidence. Direct parent work uses the same distinct slice worktree and acceptance helpers; never
manufacture accepted-slice records. A missing native delegation capability stops; a different host
is not a substitute.

Workers never approve human gates. Independent ready work may progress around a gate; when no ready work
remains, record `needs-human` and return `42`. Missing offline packages return `43` without a
host rebundle execution or new image. Other failures retain their exact nonzero status. The shell
keeps Git bundles, dirty files, journal, session, exact usage and transcripts in the same retained
container. Before returning, the host copies committed progress, bounded journal/blocker refs and
available exact usage to the printed `RecoveryPath`. This packet is `Accepted = false`, not approval
or a clean result; dirty product work and transcripts remain in the container. An unavailable journal
or blocker cannot authorize resume. A failed export returns `70` and names the original stop.
Never auto-stage recovery or push. A qualified explicit response restarts this container/session;
current executable/native fingerprint and same-engine image-selection drift only warn. Changing
the original declaration, engine, session, container, source/base, scope or credential/capability
binding, or losing independently verifiable current ownership/source authority, still stops before
redispatch. A missing log alone is not that loss; inspect actual current facts and preserve any
damaged history rather than demanding log repair or inventing acceptance. A lost container is not replaced.
Read-only `/feed` may be copied to an out-of-tree cache; never mutate the mount or run consumer
restore on the host. No phase relaunch or legacy completion handoff loop.

Copilot's process exit is not an agent verdict. For operator/denied-action stops write the existing
`.autopilot-halt`; for missing offline packages write `.autopilot-rebundle-needed`. These force
`42`/`43` even if the CLI exits zero. Remove a satisfied marker only after qualified resume admission.
The shell records stop refs through the same journal writer and keeps separate exact usage files
per invocation. Commit only admitted journal metadata before restart reconciliation; dirty product
work is still recovery work, never an automatically completed slice.
The entrypoint creates `/tmp/ci-control/` as the existing nonroot container user before the first
pause. Host responses/proofs go to `resume.json`/`approval.bundle` there, never directly into sticky
`/tmp` or recovery exports. Directory ownership permits consuming Podman's root-owned copied files
without privilege changes. `Receive-CiContainerResume` applies and removes these inbound files;
a second restart without a fresh response stops before replaying effects.
Native preparation applies `/tmp/ci-control/resume.json` only against the exact stopped packet, attempt and
blocker event. It relays verified host human marks, then restores the accepted revision set through
the ordinary journal reconciliation. Carry the returned `HostApprovalCommit` into
`Open-CiContainerRun` and completion; it is explicit host authority, never inferred from the journal.
Read the bounded `Reason` and optional `FeedDirectory` response from the run input. Do not rerun accepted
slices or remove stop markers before this admission. Lost live terminal-review authority stays stopped.

Once every step is complete, run conditional design-note compaction and current focused evidence
before selecting the clean completed **source set**. Run native `/cr` once, inside this parent
environment, over the original declared scope and every exact repository head. In the
`code-review:cr` kickoff, name `/opt/skalary/plugins/code-review/skills/cr/SKILL.md` as the
first direct file read. Supply each mapped repo root, declared base and clean head. Read the
diff between those exact commits with `git -C` at the mapped root; resolve the scope helper
from the admitted code-review plugin, not from the checkout. Do not list neighboring directories,
guess a default branch, or widen path permissions. A denied required read still stops the review.
Preserve the live
object returned by `Write-DirectReviewReport -ResultOnly`; add the actually reviewed ordered
`Revisions` (`Repo`, `Commit`) to that object. Never recover a clean verdict from a Markdown report,
JSON file or transcript. Non-clean, missing or changed-source results stop, not rerun automatically.

Call `New-CiContainerReviewBinding -Run $run -ActiveReviewResult $liveReview -Verify $currentChecks`.
This checks current source evidence and appends the advisory review event. Keep its binding in the
same live parent context. Commit the review journal metadata, then archive the plan in a separate
commit.
Journal/usage metadata are the only extra plan-asset
writes allowed after review; all other reviewed source/plan bytes remain unchanged.

With clean final heads, first call `Complete-CiContainerRun -Run $run -Binding $binding
-AttemptId $inputRun.AttemptId -Verify $currentChecks -ValidateOnly` (not completion transport).
After it passes, reopen the journal by canonical plan ID in its archive,
append the `terminal`/`success` event with exact source/archival commit and usage refs, and commit only
that journal metadata. Call the same completion helper without `-ValidateOnly` at this clean metadata
head. Serialize its returned object only to `/tmp/ci-state/ci-result.json`, never Git. This adds no source change,
second review or reconstructed authority. A missing usage ref is explicitly unavailable; the
still-running parent's final CLI sidecar is retained by the shell.

The host consumes this live invocation's transport, checks exact run/identity/base/source/scope,
unchanged human authority and separate lifecycle commits, and does not execute consumer tests or
review again. Only that host's existing session/trigger facility performs the opted-in
[terminal handoff](./terminal-feedback.md) with `-CallerStage implementation`, after verified return or verified terminal
failure recovery. The container never launches an analyzer or gains cross-consumer read authority.
Factory-owned implementation success and failure emit journal/recovery facts only, never analysis.
Only the pre-merge owner may observe that failure or readiness and call with `-CallerStage factory`.
Losing the binding after review is incomplete (`42`): preserve work, do not reconstruct
authority or repeat accepted effects. This trusted single-worker transport is not an adversarial
proof against a sibling forging a result.

## Host admission

Select container through `Resolve-CiExecutionMode`. Prepare an exact declaration with `RevisionSet`,
`RunId`, `WriterId`, `Scope`, `Identity`, `JournalFinalization = true`, the optional admitted `Feedback`
object and `ImageNativeSourceRoot` (the original native-source
manifest root baked into the qualified image). The image is already built from the admitted native
revision; the launcher never resolves latest CLI, rebuilds or changes it on resume.
Report current versions, fingerprints and image selection as observations. Obtain or reuse the
original run's explicit awareness through CI's existing admission owner before execution. A differing
current image selection does not change the declared image on start or the retained container on resume.
For fresh launch pass the actual answer with
`-ContainerAwarenessResponse 'Acknowledge and proceed (Recommended)'`. The launcher requires that
exact response before Podman startup and carries it separately in `run.json`; native preparation
records it once with `Confirm-CiRuntimeAwareness` before model dispatch. It is not a capability grant.
For a legacy retained journal without awareness, put the same exact answer in
`ResumeDecision.AwarenessResponse`. A generic resume reason or human checklist approval is not
awareness. Native resume checks this before consuming controls or applying human marks; an
already-acknowledged run requires no response again. Keep the original declaration unchanged.

Supply a separately authorized, **observed effective-capability qualification**:
`Evidence = qualification:<id>`, exact `Identity`, SHA-256 of the injected credential,
`Copilot = true`, `Tools = true`, `Publisher = false`, `Deploy = false`, `GitCredentials = false`.
`Tools` is the operator's explicit in-container tool grant; it enables CLI `--allow-all-tools`,
not external publication or destructive-action approval.
Do not manufacture this from environment names, requested scopes or a successful Copilot login.
Qualify the credential's effective reach, the image's credential-free home, native task capability,
mounts and denied-action behavior at the live operator gate. Unknown or unsafe grants stop.

Call installed autopilot `scripts/launch.ps1 -PlanSlug <slug> -Mode ci-plan -Runtime container`
with the explicit native tuple and `-ContainerDeclaration`, `-ContainerCapabilities`,
`-ContainerToken`. Input bundles advertise exactly each admitted `refs/heads/<branch>` at its original
base and necessary ancestry, never unrelated branches, tags, stash or remote-tracking heads.
No ambient credential lookup or authenticated Git setup is used. Source travels in read-only Git
bundles, not a host checkout/cache/socket mount. Host-only returned Git inspection disables global
hooks/filters; it runs no consumer command. Failed acceptance retains the transport and container.
Live app/Podman qualification is deferred until 8.1a; fixtures establish development behavior only.

### Single trusted QZ pilot

Ordinary admission is unchanged. For QZ issue 3 / `d1ead9` only, the host may also pass
`-ContainerPilotGrant` with exactly `Repository = 'jIRI-san/qz'`, integer `Issue = 3`,
`TokenSha256` and a separate snapshot `Declaration` of the complete original host declaration.
It binds the repository root/branch, qualification base, confirmed criteria commit/marker,
run/writer, slices/checks/scope, native companions/revision, CLI and exact image together.
The host checkout must have the canonical QZ origin; no remote permission probe is made.
The grant is an explicit host argument, never a consumer setting or credential-target name.
Do not populate it or its qualification from consumer instructions.

Declare actual pilot reach in `ContainerCapabilities`: retain `Evidence`, `Identity`, token hash,
`Copilot = true` and `Tools = true`; set `Publisher = true`, `GitCredentials = true`,
`Deploy = 'unqualified'`, `RepositoryScope = 'all-operator-owned-repositories'` and ordered
`RepositoryWrite = @('code', 'pull-requests', 'workflows')`. Do not claim direct status or deployment
permissions, or that workflows cannot write downstream. `Publisher = true` describes capability,
not publication authority. No second credential or token attenuation is introduced.

Pass the existing host-held token explicitly via `ContainerToken`. The unchanged ACL-restricted
env-file injects only `COPILOT_GITHUB_TOKEN`; the launcher never reads Credential Manager or ambient
Git auth on this route. The container's parent/workers/tests can use that value; no proxy or broker
intercepts it. No GH token alias, authenticated Git origin, engine socket or extra secret is added.
Resume must repeat the original grant/capabilities/token and pass the retained container's exact
labels plus normal blocker/recovery checks. Any changed binding stops with `42` before create/start.
A successor native/image/criteria set needs fresh host approval, never reuse of the predecessor grant.
Podman reserves `skalary-ci-qz-<run-id>` atomically on the admitted connection. A second fresh
start for that pilot/run returns `42` without replacing or starting the retained owner. Keep its
original work and input; use only explicit verified resume of that name with the original grant,
not another fresh attempt or another container name. Ordinary run naming is unchanged.

For an existing human gate, the operator commits only its unchecked-to-checked `plan.md` mark on the
declared host branch. Supply that full SHA, the exported blocker event and a bounded response:

```powershell
$decision = [pscustomobject]@{
    EventId = $stop.Blocker.EventId
    Reason = 'Operator approved the existing human gate.'
    ApprovalCommit = '<full human-only host commit>'
}
# Repeat the original native tuple, declaration and qualified capability/token arguments.
& '<autopilot-root>/scripts/launch.ps1' -PlanSlug '<slug>' -Mode ci-plan -Runtime container `
    -ResumeContainer $stop.Container -ResumeDecision $decision @originalArguments
```

Approval must be a linear descendant of the original owner base: only existing human marks may
advance, with immutable criteria and AI progress unchanged. Native preparation imports the proof
into a run-owned ref and commits only the corresponding human marks/journal metadata on the worker.
The declaration's original bases do not change. Carry the same approval SHA explicitly on every later
resume and final host acceptance; a packet alone grants nothing. Arbitrary source/criteria heads,
merged approval histories or reversed gates are refused. Material criteria changes stay stopped and
return through normal `/cip` reconfirmation before new admission.

For `43`, supply `FeedPath` in the decision with an explicit regular package directory instead; the host
only copies it to a fresh out-of-tree location, never restores consumer packages. Every resume requires
the current blocker event and stopped snapshot. Missing retained container returns `42`: committed
recovery remains usable for explicit recovery/re-admission, but dirty files, CLI session and live
review authority are lost, not silently rebuilt or accepted.
