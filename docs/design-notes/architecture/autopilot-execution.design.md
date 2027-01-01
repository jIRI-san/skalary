---
description: `/ci` handoff and direct autonomous plan execution across host, container, and Windows Sandbox.
globs:
  - plugins/autopilot/**
  - plugins/continue-implementation/skills/**
  - .github/{agents/autopilot.agent.md,skills/autopilot/**,skills/ci/**}
  - scripts/skalary/{EpicAutopilot,Invoke-EpicAutopilot,Get-PhaseExecutionState,DirectWorkflow,CiContainer,CiCoordination,CoordinationJournal}.ps*1
  - .autopilot*.json
---

# Autonomous plan execution

## Native resource handoff

Use host-supplied loaded paths when reviewing a local development run. A missing origin is unknown;
a file read or startup message does not establish host loading or routing.

For an explicitly approved local App In-context development run, the coordinator records the
candidate commit and selected untracked project copies in its existing owner record. It compares
their Git blob IDs before use, dispatch, resume and acceptance. Local skills, agents and helpers use those
selected paths; installed-only companions remain native. The existing App runtime identity still
describes the installed payload, not the local source or host-selected instructions. A session must
be started by a host-supported method in the seeded worktree; unavailable selection stops the run.
The owner checks this binding by instruction; the journal does not enforce local loading. This route
does not change benchmark admission or plan acceptance.

The coordinator passes `NativePublisher` (explicit local Git materialization), `NativeRevision`
(full approved commit) and `NativeCompanions` (comma-separated declared native set) to `launch.ps1`.
`NativePluginSource.psm1` archives that revision, validates launcher availability and all declared
resources/dependencies, and warns on different or unreadable launcher fingerprints. It makes the
disposable snapshot files read-only outside the consumer checkout. It never resolves
companions automatically or uses consumer/global cached copies. Configuration and criteria remain
consumer-owned; schemas, aliases and factory repair helpers come from the admitted native roots.
The selected publisher commit is a resource selector, not proof of the loaded installation's
provenance. Older manifests, different skill/agent bytes and unknown installed commit do not
bar worker launch after the owner records awareness; actual missing resources or rejected capability do.

Host CLI loads those roots with `--plugin-dir`; Sandbox maps the archive read-only; Podman builds
from it and copies the same native set into non-writable `/opt/skalary`. Phase helpers stay in
`skills/autopilot/scripts`, not an assumed root launcher closure. The retained epic wrapper passes
the same source arguments and explicit autopilot root. This changes resource location only, not the
current phase/review/execution ownership. Real host qualification remains a human gate.
Noninteractive CLI launchers select `--agent autopilot:autopilot`: the bare name can fail with
`No such agent: autopilot` in a clean native plugin environment even when skill discovery succeeds.

## CLI model requests

`launch.ps1` resolves the configured alias in the admitted generated policy. Ordinary host,
container and Sandbox inherit the alias's direct model, effort and context; explicit config
effort/context overrides still win. Retained CLI App phase/finalization and whole-container use
GPT-6.2 Sol from the admitted `RetainedCliModel` pin with high/default. Containers resolve the pin
from their image policy, not a host override. A new image/publisher revision still needs live qualification.
Existing admissions are not rewritten and failed requests are not retried on another model.
Native tasks and local App kickoffs use their own bindings. Request captures do not establish
effective routing or account availability.

## App-first coordination

For a cooperative In-context checkpoint, the coordinator names a small proof tied to the assigned
outcome before a batch. The worker reports that proof or a relevant blocker, its exact source commit
and evidence location, then ends its turn before another batch. The coordinator verifies the same
worker is idle and inspects the actual evidence and source at that commit before explicitly continuing
that session. Missing or stale proof withholds continuation. This reuses existing messages; it adds
no polling, schema or interruption of opaque work. A checkpoint does not replace final-result
acceptance or integration. Instruction tests verify this contract, not live App behavior; the
candidate-matched local-dogfood App trial in DEC-8 remains a separate acceptance requirement.

The In-context coordinator judges each proof against the confirmed outcome and tolerances, not
activity alone. Verified blocker narrowing can justify continuation; a low-value tangent gets at
most one goal-aligned correction before the affected slice pauses. Existing agreement disposition
and legacy-plan rules remain authoritative. These are cooperative instructions, not an automatic
classifier or interruption of opaque work.

Journals are best-effort operational logs, not execution or completion authority. Missing or damaged
history warns; preserve its bytes and inspect actual current ownership, source and proof instead.
Strict historical readers may refuse reuse without stopping independently proved work or demanding
new run/finalization admission. Unknown active effects, missing live authority and human/effect
permissions still block affected work; missing log entries do not manufacture those facts.

On interruption, the App owner reconciles available journal and decision records against the
same worker, assignment, criteria, source, acknowledged proof and correction usage. It attempts to record
continuation intent before sending and never repeats a continuation whose effect is unknown. A
used correction stays used, while verified progress can still permit continuation. Missing bindings
pause only the affected slice; the local runner's command cursor is not an App acknowledgement.
Resume's clean-checkout requirement may require a criteria-checked commit of owner records; that
commit neither changes the worker source nor accepts its checkpoint.

An explicitly admitted native App benchmark is the only run-scoped model exception. Canonical
`scripts/skalary/CiCoordination.psm1` owns `Get-CiModelRequest`: compare the run context's optional
`BenchmarkModel` with the independently retained expected selection, copy the ordinary request,
then replace only `model` and remove `auto_tier` for `gpt-6.1-sol`/`gpt-6.2-sol`. All non-model
fields, including absent effort/context, stay unchanged; `-Grader` preserves the separate fixed
grading request. Both arms share the same implementation. No alias, CLI launcher or shared eval
runner changes. The admitted CI companion supplies this helper to CIP/autopilot/CR/DR.

`New-CiRevisionSet -BenchmarkModel` adds the scalar only when explicitly selected. Journal open and
resume require the same `-ExpectedBenchmarkModel`; the existing header comparison rejects changed
or dropped context. Resume carries it into the reconstructed set. Old sets/headers omit the field
and preserve their original shape. Measured prompts carry the bounded selection alongside unchanged admission; recipients check it
before work, after compaction and before nested dispatch, including planning applicability and
autopilot's own internal CR. Lost expected context is a stop, not permission to revert to ordinary
defaults. Fixture/report/worker text cannot opt in. Captured requests cover f98613 step 3.1's
offline protocol, not actual App execution. DEC-16 adds a descriptive project candidate binding
through existing request and journal owners; it is separate from the strict source-qualified route
below. Human admission remains a separate gate. Neither route changes ordinary native distribution.

The explicit `BenchmarkSource` exception now binds `benchmark-project`, publisher `Revision`,
committed `FixtureCommit`, `PayloadSha256` and ordered `Companions` through revision-set admission,
request construction, runtime identity and journal resume. `Test-CiBenchmarkSource` executes only
from the projected CI helper and checks exact current HEAD/fixture ancestry, immutable projection
inputs and complete bytes, plus fresh caller-supplied loaded origins. Independently selected
`RequiredOrigin` paths bind the active skill and used non-checker helpers per operation; every path
needs evidence, true-origin skill/agent selectors are checked, and active autopilot/CR/DR agents are
mandatory. Admission/runtime/journal/resume thread the same requirements, not a set derived from
observations. Nested dispatch adds the requested agent; child startup requires its own role's
skill/helpers. `Get-CiModelRequest` selects
only evidence-qualified `autopilot`/`cr`/`dr` project agents; ordinary plugin-qualified routing is unchanged.
Where true instruction origins are unavailable, `New-CiBenchmarkCanaryBootstrap` constructs only
an explicitly authorized marker request with the original role settings. Typed responses bind to
the exact resource/projection/head and current host context ID/epoch. When the host creates the
recipient, construct the marker request first; reconstruct and consume typed evidence in one later
admission invocation using the original live request and actual response/recipient/workspace
association. The helper validates supplied observations, not host capability. `Get-CiModelRequest` consumes
them once after validation; host-allocated evidence requires same-recipient continuation, not a new
dispatch. Native task bootstrap emits the required task shape; the session shape remains supported.
Runtime/admission/journal inspections do not consume evidence. Resume requires a fresh
epoch and evidence, never persisted tickets. Every helper row independently records actual
projected-path/hash execution (and context/epoch on the canary path). Known fallback, mixed,
serialized, stale/replayed or cross-context evidence refuses; unknown live host support stays gated.
Expectations are independently retained, not recovered from the journal or worker prose.
Actual App origin evidence is external: captured fixtures exercise rejection, not source discovery.
Child startup repeats the local check before mutation; strict-route qualification remains a separate
human gate, independently of write containment and tool approvals.

The DEC-16 descriptive route carries `{ Revision, Companions, ProjectPaths }` as
`BenchmarkCandidate`, with an independent expected value, through measured requests, revision sets
and journal resume. Candidate paths declare intended project resources; they are not checked for
existence, hashes, origins, loading, helper execution or isolation. A declared project agent maps to
its plain selector; missing or changed expected context stops. Keep candidate revision separate from
installed runtime `Identity`; do not infer effective routing or loaded instructions from either.
This route is mutually exclusive with strict `BenchmarkSource`, preserves ordinary defaults and
does not qualify controlled comparison.
Agent instructions must apply strict projected-source checks only when `BenchmarkSource` is admitted.
DEC-16 retains the distinct worker worktree, declared write roots and real permission precautions,
but never makes isolation qualification a gate; effective isolation remains unknown.

Priority tradeoffs use the confirmed agreement, not blanket escalation: Must remains operator-owned,
Should returns to the existing App/container orchestrator, and Could stays with the implementor
within the agreement. Accepted alternatives and routine in-bounds work need no repeat prompt.
The agent carries this contract for isolated workers; CI owns its full policy
([plan workflow](plan-workflow.design.md)). Optional omission cannot change a limit, bypass a human
gate or invalidate required dependent behavior. Unavailable operator input withholds only the
affected path; workers return reasons/consequences to existing owner records, never write its journal.
Routing guidance is not disposition/completion acceptance or live model-compliance proof.

Installed CI distinguishes the app coordinator, explicit App CI workers and retained non-app routes.
Public CI has only in context/container, not extent/host/Sandbox menus. `Resolve-CiExecutionMode`
maps old defaults explicitly; old bounded scope requires reconciliation and unsupported hosts stop.
Whole-container ownership uses the qualified-image `ci-plan` route; missing image, credential
qualification or live result stops, with no per-phase/host escape. Live qualification remains deferred.

Ordinary local App CI retains the current coordinator and creates one persistent implementor for
the plan run. The implementor keeps its worktree, dependency setup and test environment when it
takes the next ready step. App Autopilot only changes handling of reversible decisions. Native
support agents stay in that environment under the role budget; the implementor remains the sole
product writer. It reports an unchecked committed candidate, and the coordinator accepts and
marks it independently of archive or finalization. A lost session preserves its worktree and
commits without automatic replacement. The retained routes below do not change.

Every fresh ordinary App implementor starts setup-only, requesting the policy profile once.
It reports host-provided model/effort/context and observation sources through one coordinator
message or its startup reply, then waits without other tools or plan work. Unknowns stay unknown;
available host observations take precedence over self-report. Missing or mismatched settings go
promptly to the operator: confirm a manual change, accept current settings for this worker/run,
or pause (default). Report context as `default` or `long_context`, not an assumed picker label.
An unreported value is not a mismatch. Manual correction gets one fresh report, not an automatic repair loop.
Only schema-unsupported setting fields may be omitted in setup; rejected/uncertain launches never
trigger model experiments or replacement children. The same worker receives the actual assignment
after a match or explicit operator choice and normal binding checks. This changes neither confirmed
plan/benchmark requirements nor CLI/container or retained-route policy.

At accepted phase boundaries, the coordinator considers conversation compaction before the next
assignment only for substantial accumulated investigation or a substantially different next outcome.
The installed local implementor guide owns the short conversational handoff and recovery rules:
retain goal/non-goals, plan/criteria references, accepted commit, blockers, discoveries and next
outcome; reread binding criteria and inspect current Git/base before editing. Keep the same session
and environment, with no new file or journal gate. Native compaction requires an exposed session
control and observable completion; ordinary messages/slash-command text do not prove it. Unsupported,
failed or uncertain compaction is reported and falls back to context refresh, not a claim of reduced
history or a dispatch prerequisite. Do not compact between required live review and its acceptance;
summaries cannot restore live authority. This is separate from design-note finalization compaction.

The App CI plan implementor's standing agent instructions also reload current phase context after
any automatic/manual conversation compaction, including mid-phase, without waiting for another
assignment. Reload the local guide, confirmed plan/protected criteria, assigned phase/step and
dependencies/human gates, applicable design/architecture notes and coordinator assignment/accepted
base. Inspect branch/HEAD/dirty work, preserving accepted and in-progress changes. Missing, ambiguous
or conflicting bindings return to the coordinator before affected implementation. Lost live review
authority stops affected acceptance/finalization; no summary/report reconstruction or automatic
terminal-review rerun. This is instruction-driven recovery, not a guaranteed host callback.

CI ships a request-activated native `context-compaction` extension with `compact_current_context`.
It verifies the joined/invocation session identity, rejects concurrent calls, and invokes only
`session.rpc.history.compact` with fixed preservation instructions. No target ID, transcript writes,
custom summarizer, scheduler, automatic retry or new acceptance record. The coordinator asks the
implementor to use its own tool; a coordinator invocation compacts only the coordinator.
Results expose native token/message counts, bounded context usage and the observed root completion
outcome, never summary/transcript contents. Missing completion stays unknown; unavailable RPC and
failed/uncertain calls surface errors. Listeners exist only during the tool call: this is not an
always-on post-compaction hook. Existing standing recovery instructions cover automatic compaction.

App local slice workers are full native sessions/worktrees with the plugin-qualified
`autopilot:autopilot` agent, interactive mode and exact integration branch, HEAD and native binding.
New coordinated local CI sessions resolve `AppKickoffRoles` from the generated alias asset:
implementors use `primary-model-mid`; coordinators and finalizers use `primary-model-high`.
The profile supplies the direct model and effort explicitly, without an Auto tier. Only new
coordinators use `AppCoordinatorContext` (`default`); implementors and finalizers keep the
shared alias context (`default`). All shipped kickoffs request `default` to limit cost and avoid
long-context inheritance when the App does not reliably apply a child's requested tier.
Explicit benchmark requests and previously admitted settings are
unchanged. Effective routing need not be observable;
known rejection or substitution stops with `42`, without a retry on another model/runtime.
The App displays `autopilot`, but its unqualified
name does not resolve at session creation. One parent declares ready
step IDs, concrete write paths and focused/combined checks. `Get-PlanExecutionWave` excludes active
IDs, allows disjoint dependency-ready steps across phases and serializes shared/unknown writers.
The parent integrates exact results serially, by fast-forward or ordinary local merge, with current
combined evidence. A merge conflict stops without overwriting a sibling. No recursive
coordinator, worker PR or fabricated usage. Worker checklists grant no human approval.
Before dispatch, name required same-context review ownership and permitted report paths. A worker
cannot borrow the owner's live review; if review and atomic source/progress conflict, stop for a
scoped decision. Source-only results remain refused. Paired confined ignored temporary
`-EvidenceTestId`/`-EvidenceResultPath` output is test data, not an authority receipt, and is removed
after inspection.

On Windows the split App runtime has no `--version` command. Journal admission takes its
version from the executing `copilot-runtime.exe` product stamp after checking ancestry and the
loaded sibling `runtime.node`. `CliSha256` hashes the two lowercase SHA-256 digests in host/engine
order, separated by a colon. Standalone CLI identities retain their original version probe and hash.

An authorized PR description summarizes intent, high-level approach and relevant limitations. Exact
commits and validation results still feed acceptance and recovery; they are not a reviewer-facing report.

Slice result checks compare the dispatch-base checklist via `Get-PlanMetadata -PlanContent`, not
later sibling progress in integration. They allow only one assigned ready AI mark, unchanged plan
content and declared source writes. `ExpectedIntegrationCommit` binds the current integration head;
movement invalidates the old check and requires ancestry/scope/interface and combined evidence
revalidation. `RequiresIntegrationRevalidation` is a signal, not acceptance proof.

`CiCoordination.psm1` binds the owner plan baseline to an explicit ordered repo/base/branch set,
slice dependencies, write scopes, interface owners and combined checks before dispatch. Owner results
reuse the app slice checker; foreign results prove clean ancestry and scope without copied owner-plan
authority. The parent records exact integrated results; accepted IDs do not become ready again.
The default barrier waits on every declared result and runs one live callback over all current exact heads.
Slice checks are declared before dispatch (defaulting to combined checks); `RequiredSlice` selects
a prerequisite group without requiring unfinished dependents. `Complete-CiForeignStep` requires
all foreign slices for one owner AI step and fresh declared evidence over every exact repo head,
then marks only that owner step. Commit the mark before dispatch so the app checker sees real
`[after:]` prerequisites at the worker's start commit. Human gates and failed/partial progress stay
unchecked. A recorded integration alone cannot complete owner progress.
A late base move requires new explicit heads and fresh combined evidence; partial failure preserves
accepted work, not a successful barrier. Interface semantics remain protected by the owner criteria
and coordinator inspection, not an extra checksum/approval framework. Repo integration stays serial
and separate from remote publication. Two-repo tests are development evidence, not live qualification.

For a lost non-terminal App review, one explicitly operator-requested same-scope replacement is
reviewed at the exact committed candidate. The owner keeps the fresh result, current evidence and
worker-result check together through integration, then records the advisory report. No report or
transcript restores lost authority; terminal-review recovery is unchanged.

`CoordinationJournal.psm1` appends one consumer-plan-local `assets/coordination-<run-id>.jsonl`.
New local in-context App runs hash the enabled companion directories from the loaded installation
parent, not a publisher materialization. The coordinator and workers establish loaded roots; the
helper validates manifests, dependencies and declared source files, then fingerprints package
paths and bytes. An empty App `NativeRevision` identifies this route. Snapshot-bound App journals
and retained launchers continue to use full publisher revisions; no in-place journal migration.
The portable header carries criteria and ordered repo/base/branch/slice/interface/check declarations,
actual CLI version/executable hash, observed host/runtime, native revision/companions/payload digest,
and exact Podman image ID where applicable. CLI version parsing accepts the bounded observed
Copilot banner/update notice and stores only its single canonical version; failed, absent,
ambiguous or unknown output records a null observation with a bounded `UnavailableReasons` entry.
Missing provenance is not a fabricated revision. If the App host is absent from the executing
process ancestry, its version and fingerprint are unavailable observations rather than blockers.
When the host is observed, collection still checks its actual loaded, regular unlinked `runtime.node`.
Actual missing/linked executables or companion
resources, invalid roots and execution-mode changes still fail. The header omits local roots. One coordinator owns stable
run/writer/event IDs; exclusive file access orders appends and identical events reconcile once.
Short metadata reasons, ordered artifact/commit/evidence/session/usage pointers and explicit
withheld/missing refs explain dispatch, waits, redirects, decisions, reviews and terminal failures.
no source, prompts, transcripts, credentials, guessed cost or duplicate approval authority.

The journal integration wrapper calls the real acceptance helper before recording exact
dispatch/result/integration refs. Journal-only progress is committed between worker intervals so
Git acceptance stays clean. Dependent dispatch binds its actual current start, not the original
repo base. Restart uses only the journal plus an explicit root map and newly collected runtime
identity: revalidate criteria, branches, ancestry, declared source/checklist scope and accepted
commits, then require fresh interface/evidence/review checks. Outstanding dispatches stay active
until authoritative session/result reconciliation records a refusal or integration; interruption
does not permit duplicate work. Version/provenance/fingerprint drift warns and appends a
`RuntimeObservation` to existing verification events with outcome `started`, never passing evidence.
The original header remains unchanged and remains the read handle's authority; repeated observations
do not duplicate events. Changed writer, runtime mode, companion declaration, incomplete evidence or
a partial JSONL tail stops without resetting/truncating or switching runtimes.
Archived-plan recovery stays read-only: it reports drift but never appends to or dirties an archived
source while restoring historical acceptance.

`Close-CiJournalHistory` is a separate owner-only App history operation for one completed,
unaccepted slice. It validates the declaration, criteria, prior accepted integrations and exact
source/completion refs before appending terminal/refused metadata. Immediate replay tolerates only
the exact uncommitted journal append; identical committed replay is also idempotent. It returns
only history status and never restores acceptance or changes ordinary resume and human gates.
The benchmark project's exact revision/payload and source observations remain mandatory on open
and resume. Ordinary advisory runtime drift does not relax measured-source comparability.

Admission requires explicit environment awareness once per run, not version equality.
Ordinary App retains run ID, owner and answer in its existing `unattended-decissions.md` entry;
issue/container owners call `Confirm-CiRuntimeAwareness` on their journal before execution.
The helper reuses a fixed `runtime-awareness` decision event without new fields/header changes,
returns `needs-human` without writing for absent/dismissed/details/mixed answers, and accepts only
the exact acknowledgment label. It checks criteria before recording and preserves journal integrity.
Resume/later drift reuses the event; legacy runs obtain missing awareness once, new runs separately.
Workers inherit their owner's same-run record without prompting; acknowledgment is neither
successful evidence nor effect permission. Opening/reading a journal alone is not admission.
Instruction fixtures cover App/unattended handoff, not live UI or model obedience.

Retained bootstrap readiness retains all completed human/AI steps as dependency context when selecting ready
AI siblings in the first unfinished phase. Only ready siblings are execution candidates; completed
same-phase and earlier-phase prerequisites remain visible to canonical admission.
New `-DependencyReady` admission removes only phase order, retaining plan/step prerequisites and
criteria. An independent later step can run during a human wait; dependent cutover still waits.

App container/Sandbox dispatch uses `app-phase`/`app-finalization` from a distinct owned transport
checkout, with explicit source/head/work branch. Settings override only the in-memory config.
The new modes bypass legacy PR-close/whole-plan loops; partial phases retain operator action `42`,
offline rebundle `43` remains distinct, outputs stay recoverable, and local acceptance is separate
from launcher exit/sentinels. Existing auth/feed/toolchain/usage mechanisms remain.

App-phase/finalization entrypoints skip the host's shared stale-session sweep and report retention.
Unrelated old `autopilot-sessions` directories are not app cleanup candidates. Retained non-app modes
keep their existing 24-hour sweep; app cleanup remains separately operator-authorized.

App outputs and exact usage sidecars stay outside Git until the clean transport checkout moves to
the inspected worker head. The coordinator imports/commits the archive-aware ledger there before
local acceptance; it never creates a stale active-plan ledger. App containers remain recoverable,
with unique names per visit. Sandbox retains a Git bundle plus tracked recovery patch and ordinary
non-ignored untracked files; links fail visibly. Neither runtime auto-stages dirty app work.
New app result acceptance takes `ReviewedSourceCommit` and `RunId`, requiring that completed active
source and byte-identical archival at every lifecycle commit. Only journal/usage metadata may change;
there is no learning-commit dependency. Current review and evidence belong to the caller.
The checker parses steps from the plan blob at the claimed source commit, not the later archived
checklist. Asset links such as `- [Intent](assets/intent.md)` are not steps.

VS Code's existing direct/host/epic/factory routes and configured effort/context remain; new native
VS Code coordination is deferred because 1.141 creation/inspection cannot prove exact worker settings.
Required shared launchers remain installed. Live app/isolated acceptance and VS Code preservation
are human gates, not results inferred from static tests.

For app Podman/Sandbox finalization only, coordinator compaction/source edits precede final evidence
and the sole CR at the clean completed source. `Write-DirectReviewReport -ResultOnly` returns its
validated live object without a report write. The original result and exact source/ordered scope gate
one lifecycle-only target; `APP_CI_LIFECYCLE_ONLY=true` prevents duplicate review/compaction/source edits.
New app lifecycle archives that source directly, with journal/usage metadata and no old feedback
commands. Result acceptance supplies the
original `ActiveReviewResult` and `RequestedScope` to the existing checker, which refuses missing,
non-clean, stale or wrong-scope authority and changed reviewed source. The caller still inspects
actual source preservation, current bytes and lifecycle/usage scope. Lost live authority stops without
reconstruction or automatic unchanged-scope rerun. Native and retained non-app review ownership stays.

Native App finalizers, ordinary or finalization-only, use `Write-DirectReviewReport -ResultOnly`
for exact-source archival and own their live evidence. For finalization-only, kickoff carries
the new declaration/run and source/native binding; compaction needing source edits stops for
separate authorization. The parent accepts the worker-owned reviewed source/run, never reconstructed
coordinator authority. Tracked reports are not part of this archive lifecycle.

The native local App owner admits at most two observed terminal CR starts under the original archive
grant: the initial sign-off and one retry for a proved in-scope repair. Run and source identities
remain exact per attempt, not budget keys. An unknown worker dispatch blocks a replacement until
reconciled; the worker never self-dispatches or infers archive permission from admission or history.
For a proved native local retry only, the coordinator passes the original `InheritedAwarenessRef`
separately from the new `RunId` when authorization and advisories are unchanged. The finalizer
checks the attempt binding without requiring the original acknowledgment to use the new run ID.
An explicit targeted continuation binds one extra start to the owner effort and preceding
observed start/count, not the next run ID. Admission still requires changed exact source,
verified scope and the approved focused proof. A later observed start invalidates that extension;
details, dismissal, inspection and stop supply none.
The coordinator carries relevant shared-contract regressions from the accepted handback in the
finalizer's existing verification list. Reuse current proof or run only the affected selectors at
the exact archive source; a clean live CR cannot substitute for missing required test evidence.

Plan 2dd53a is bounded delivery by operator decision: native acceptance and Docker phase/usage evidence
are retained; Docker finalization/rebundle/cap/failure, Sandbox and VS Code live rollout are deferred,
not passed. The deferral does not establish runtime support or relax future rollout checks.

## Dubious decisions

The opt-in local intent gate trusts the owner's declared next proof and decision-conflict labels.
It checks actual source/scope activity and proof-bound obligation reduction, but does not infer semantic relevance
from arbitrary commands or contain a trusted callback. A dishonest label or bypass can evade it.
This keeps the first runner proof small; revisit only with observed missed detours, not a generic
classifier or host-wide enforcement claim.

The journal trusts the single coordinator's short metadata summaries and observed host/image
identity. File exclusivity is append serialization, not a multi-process ownership/security service;
it cannot prevent a trusted caller impersonating the same writer ID. Existing physical plan-file
guards precede append opens; no new native interop or transactional remote log is introduced.
Journal records remain advisory and never restore a live review verdict.

Version equality is not a compatibility gate in this trusted local workflow. Older or newer
payloads with unverifiable provenance can fail during real execution instead of preflight.
Record that tradeoff through once-per-run awareness; keep functional checks and the original run
declaration rather than adding a compatibility matrix or automatic repair.

## Opt-in local intent checkpoints

`CiCoordination.psm1` also owns the in-memory `New-CiIntentGate` / `Invoke-CiControlledBatch` pair.
It reuses the revision set, dependency readiness, Git criteria baseline and confined plan reads;
no new scheduler, policy store or journal writer. Bind the original protected agreement, assignment,
next demonstration, assigned start and accepted predecessors separately. Recreate context at handoff
or compaction from the current revision set, never from a summary claiming acceptance.
The first constructor requires a clean exact assignment. Recovery uses the same owner's journal,
not a new gate that clears an intervention.

`Invoke-CiIntentRunner.ps1 -OptIn` is the actual single-slice local command entrypoint; it owns the gate
and command batching, rather than asking workers to label their own detours. Inspect at start and
before the next batch after the first observed commit or ten scheduled command completions, whichever
comes first, plus before an owner-declared direction change. Opaque command internals are not counted.
The owner supplies commands and one optional bounded corrective command. Criteria are checked before
each command. After redirect, inspect the correction's actual effect before the pending batch.

Every declared `DirectionChange`, including a first/corrective command, requires the trusted owner's
fresh read-only `-AssessDirection(proposal, context, allowedWritePath)` callback. It sees the actual
command and loaded protected agreement/assignment/source/scope. Return one complete hashtable:
`Proof`, `WritePath`, `ReopensDecision`, boolean `MaterialChange`. Explicit empty arrays mean no
writes or reopened decisions. Feed that disposition to the existing gate; never substitute the
original proof/full scope for an unassessed proposal. Missing/multiple/incomplete assessments withhold
with `insufficient-evidence`, exit `42`. Prior measured progress or the bounded correction does not
authorize another direction; reassess before release. An aligned direction continues without input.

Source hashes and commits record activity only. The runner-owned proof observer returns stable
`Remaining` obligation IDs alongside its status, concrete blocker and evidence reference. A strict
subset of the best known failed set is progress even while the overall check still fails; an initial
failure establishes a baseline, not progress. A new passing proof advances it. Unknown/missing
observations and changes to blocker prose, references or arbitrary test totals do not. Preserve the
best known set so regressions/repeated claims cannot recycle progress. Two non-progress observations
redirect once; continued churn after the one corrective command pauses only that gate. An independent
slice can still execute. Waiting checks are not terminated. Semantic decisions remain explicit and
owner-only; no natural-language verdict is inferred, and no model call is made.

Commands submitted to this entrypoint are **runner-controlled**. App conversations, arbitrary tool
calls and opaque command internals are **observation-only**; no hook is installed and no real-host
qualification is implied. Material changes need operator authority; moved source is insufficient
evidence. Persistence is separately opted into with the existing owner journal handle.

### Journal-bound local recovery

The owner may pass `-Journal <handle>` to the runner for a distinct slice worktree. The same
single writer appends bounded `checkpoint` metadata alongside ordinary run events. Each record
binds assigned start, exact accepted predecessor results, integration revision, proof, gate
observation/decision and command cursor. The command recipe is a digest, never executable text,
arguments, output or a transcript. Criteria/assignment remain in their original plan and journal
header; planned completion is not acceptance.

On fresh context/process, recollect runtime/native identity and use `Resume-CiCoordinationJournal`.
The runner rereads actual acceptance, protected criteria and the last slice checkpoint before an
action. `Restore-CiJournalAcceptance` rebuilds accepted results from records rather than retaining
an in-memory claim. Only commits to this journal may advance integration during an interrupted
local recipe; other integration changes, changed recipes/proofs/accepted results or moved worker
HEAD or retained contents require reconciliation. Preserve dirty worker files. Commit journal-only progress in the
owner checkout between visits; the owner remains clean for acceptance checks.

Checkpoints before/after each command distinguish a completed cursor from an uncertain effect.
Interruption after `started` but before `completed` returns insufficient evidence (`42`) without
repeating the command, even when it may have run. This is not transactional exactly-once execution.
The completed cursor binds the post-command worker source fingerprint separately from the
pre-command proof observation. Reuse `Get-CiIntentObservation` without a proof callback to capture
that acknowledgement; do not overwrite the proof baseline with it. Compare a fresh fingerprint
before any resumed action **or an already-completed recipe's exit zero**, even when HEAD is
unchanged. Missing acknowledgement fingerprints are not inferred from older checkpoints.
No worker commit or additional state store is required.
Completed commands stay skipped; a pending redirect retains its single correction allowance and
its later measured effect, and a pause stays paused. Independent slices remain eligible.
Healthy and unknown observations remain distinct; history is not current test/review authority.
Stable event IDs deduplicate byte-equivalent redelivery; conflicting payloads and unknown/sensitive
fields are refused, not stripped or inferred. Replaying a retained pause without changed source,
proof, gate/cursor or assessment facts appends nothing; repeat-only pause wording/activity does not
become a new event under a new sequence ID. Changed observations remain recordable while paused.

Replay `tests\skalary\fixtures\Invoke-IntentRecoveryDemo.ps1 -Scenario Redirect|Pause|Uncertain`
with one literal scenario per invocation. Disposable worktrees contain an actually integrated
predecessor and an open dependent step. Separate PowerShell processes reconstruct only from the
same journal and Git sources. `Redirect` interrupts after withholding the next action, then resumes
the bounded correction and observes its narrowed failing proof before release. `Pause` retains
the stop and an earlier unknown observation; `Uncertain` preserves an unacknowledged effect without
repeating it. These are local runner proofs, not App/Podman live or overlapping-worker qualification.
The paired `Retained` and `ChangedBytes` scenarios run one command leaving `app.ps1` dirty, then
reopen the actual journal in a fresh process with the same worker HEAD. Unchanged contents return
zero without another command; restoring the original contents returns `42`, preserves that drift,
and does not claim the completed cursor's effects are still present.
Focused `test:IntentMonitor.ContextRecovery`, `test:IntentMonitor.JournalReplay` and
`test:IntentMonitor.UncertainRecovery` cases live in `tests/skalary/IntentMonitorRecovery.Tests.ps1`;
select one at a time to keep process/Git recovery within the focused deadline.

Focused cases in `tests/skalary/IntentMonitor.Tests.ps1` are selected individually with
`scripts/skalary/Run-UnitTests.ps1 -TestPath tests/skalary/IntentMonitor.Tests.ps1
-TestName '*test:IntentMonitor.ProgressDecision*'` or `'*test:IntentMonitor.ContextRecovery*'`.
Separate bounded cases cover actual runner correction/cadence, churn, stalls and waiting.
Replay without Pester using `tests\skalary\fixtures\Invoke-IntentMonitorDemo.ps1 -Scenario Churn`,
`-Scenario Correction` or `-Scenario DirectionChange`. Each runs the actual entrypoint in a disposable
Git worktree while step 1.1 remains open. Ten bookkeeping commands with the same failing proof cause
`finish-runnable-proof` to be withheld. One bookkeeping-only correction still does not narrow the
proof: pause that slice while an independent command runs. In the first-commit replay, the owner
correction makes the local app runnable while its answer remains wrong; that measured reduction
releases `finish-runnable-proof`, which produces the observed answer `42`. No worker supplies a
different proof label or `ReopensDecision` to cause those interventions.
The paired `-Scenario DirectionProposal -DirectionAssessment reopened|aligned` replay runs the same
`prepare-proof` first, then the same benign proposed command. Despite measured narrowing, a reopened
decision withholds it while the aligned assessment releases it. `missing`/`ambiguous` withhold, and
`-Scenario DirectionFirst -DirectionAssessment missing` withholds the first flagged command.
The existing direction-change replay with `-DirectionAssessment reopened` verifies that even a
measurably useful bounded correction cannot release the still-conflicting proposal.
The exact three bounded historical paraphrases and source/hash-prefix references live in
[`intent-monitor-prefixes.json`](../../../tests/skalary/fixtures/intent-monitor-prefixes.json).
They contain no later correction: taskbar turns 399-401, proxy turns 131-134 and legitimate
duplicate-start correction turn 142. Their direction labels are explicit replay assessments,
not claims of automatic natural-language judgment or live prevention on those historical runs.

## Whole-container CI

`launch.ps1 -PlanSlug` selects an exact active plan folder; baseline checks use that inventory
entry's canonical plan ID, not its date-prefixed folder name. Archived folders cannot launch.
The launcher dispatches `ci-plan` before legacy configuration, credential lookup, remote Git setup
or offline rebundling. `launch-ci-container.ps1` uses an explicitly qualified exact image, one
container and one CLI parent session across phases, internal native worktrees, checks and final CR.
Source crosses as read-only Git bundles advertising only each admitted integration branch at its
original base and necessary ancestry; unrelated branches/tags/stash/remote refs are excluded.
Recovery adds only this run's `skalary-ci-<run-id>-*` branches and `refs/skalary/ci/<run-id>/` refs.
Native plugin-source materialization remains separate. No host checkout, home/cache or engine socket is mounted.
For headless reads, loading a native plugin does not grant filesystem access. Pass each admitted
plugin to `--plugin-dir` and the read-only native payload (including its identity manifest) to
`--add-dir`. Whole-container tooling also names the root-owned CLI package directory,
private mapped input/result directory `/tmp/ci-state`, `/home/autopilot/ci-workers`, each mapped foreign repo,
and any admitted feed. `/work` is the current directory. Do not grant the whole filesystem or
`/tmp`: credential home, raw Git bundles, transcripts and recovery/control transport are not CLI
input directories. Worker Git worktrees are outside `/work` and outside temporary storage: a parent
tool write under `/tmp` did not establish that implementation delegates could work there.
These are CLI path approvals, not a sandbox against trusted tools.
On successful return, bundle inspection disables system/global Git configuration. The original
host checkout's final `git status` retains only its admitted `core.autocrlf` value (`true`,
`false` or `input`); do not change the checkout, ignore whitespace, or restore external filters.
Actual edits and untracked files still block acceptance.
Set `COPILOT_AUTO_UPDATE=false` before native identity measurement and keep it through the CLI,
export and resume: a newer cached CLI must not replace the admitted version mid-run. Native
preparation commits journal-only admission on the clean owner base before the first model turn so
even a first-turn permission refusal has a recoverable journal. The agent reopens that same journal.
`tests/autopilot/podman-ci-path-smoke.py` runs the real entrypoint against a loopback model on a
network-disabled image. With only fixture inputs it exercises guide, manifest, run declaration,
repo and feed reads, the PowerShell plan helper, Git worktree creation, a native general-purpose task
writing and committing in its assigned checkout, a result-directory write, and a denied read on an
unrelated mount. Use `--review-only` on the same entrypoint/fixture to skip producer and
other unrelated probes when diagnosing review access. For a prepared-source diagnostic with an
explicit `review-base:<owner>:<full-commit>` scope, verify the original base is an ancestor of
the execution snapshot, list the inherited product changes, and read a representative inherited
patch absent from the execution-base diff. Scope equality alone is not proof of coverage.
A real `code-review:cr` task reads its installed skill, checks the Git head,
invokes the native scope helper and reads the change. `--replay-review-denial` isolates the
old working-directory-relative probe in that same role. Neither mode issues a review verdict.
Its scripted model and exit-42 run are not hosted behavior or delivery evidence.
Podman inspect reports a bare image ID for both images and retained containers; the launcher
compares it with the 64 hex digits of the journal's `sha256:` identity. `DockerImageId` is the
existing wire field, not an engine choice. Retain the same Podman connection throughout the run.
The retained bootstrap launchers are unchanged and remain available through cutover.

Admission carries the original revision set, run/writer, ordered scope, qualified runtime identity,
and original `native-source.json` root baked into the image. `Get-CiRuntimeIdentity` accepts that
explicit path mapping only at `/opt/skalary` in container mode; root/companion declarations and
actual regular read-only resources remain checked. Provenance and hashes are advisory observations.
The npm CLI link resolves to its actual
executable for identity. Resume restarts the same retained image/container/session, not another
phase process, newly built image or host route.

`ContainerCurrentIdentity` / `CurrentIdentity` carries current host image/version observations
separately from the original `ContainerDeclaration` / `Declaration`. Image-selection drift warns;
fresh dispatch uses the declared image and resume inspects/restarts the retained container without
requiring the currently selected image. Preparation records actual runtime drift separately.
Recovery packets, live review bindings and returned results still carry the original identity;
exact declaration, session, source, scope, credential and capability checks remain enforced.
Declaration-only readers, including the container owner's reopening example, use `-DeclarationOnly`, which compares the original identity exactly
without treating it as a fresh observation. Host selections travel in existing input/control
metadata and get separate observation events from the executing runtime; neither rewrites authority.
Fresh host launch requires `ContainerAwarenessResponse`; `run.json` carries the exact operator
answer outside the declaration. Native preparation records awareness before model dispatch.
Legacy resume uses the separate `ResumeDecision.AwarenessResponse` in existing control metadata,
validated before human checklist effects or control consumption. `Confirm-CiRuntimeAwareness`
reuses the original journal's acknowledgment; generic resume approval never substitutes for it.

An operator-qualified effective grant binds the credential hash and exact identity to observed
Copilot access and denied Git/publisher/deploy reach. Unknown grants stop; names or successful
login are insufficient. Its separate explicit `Tools` grant enables in-container CLI tools,
not publication or destructive-action approval. The environment injects only `COPILOT_GITHUB_TOKEN`,
without `GH_TOKEN`, ADO auth or legacy authenticated Git. Bundled origins are removed. The image's
credential-free home and native task capability require live qualification at 8.1a. Siblings and
tests share trust; prompts/worktrees do not isolate them from the allowed credential.

REQ-13 adds only the host's explicit `ContainerPilotGrant` for QZ issue 3 / `d1ead9`.
It contains the complete original declaration snapshot, repository/issue and token hash.
Admission matches all declaration bytes (including bases, criteria, run, scope, native/CLI/image)
and the single checkout's canonical QZ origin before any Podman operation. No grant means the
unchanged Copilot-only refusal. Pilot capabilities truthfully set `Publisher`/`GitCredentials`
true, `Deploy = 'unqualified'`, `RepositoryScope = 'all-operator-owned-repositories'` and
`RepositoryWrite = @('code', 'pull-requests', 'workflows')`. Direct status/deployment reach remains
unknown; workflow writes can have downstream effects. The capability declaration travels in the
run input, and retained labels bind both capabilities and pilot grant on resume.
Pilot creation uses the stable `skalary-ci-qz-<run-id>` name on the admitted Podman connection.
Podman's atomic create/name reservation, without replacement or deletion, refuses a duplicate
fresh start with `42` and preserves the original mount, attempt and work. Only explicit resume
of that name may pass the existing stopped-container/blocker checks. Ordinary random names stay
unchanged. `RepositoryWrite` must contain exactly the three ordered string elements, not a joined
permission string hidden in one array element.
The existing host-held token/env-file handoff is unchanged: no broker, ambient lookup, extra
credential or global default. This is trusted local execution, not token attenuation.
Parent/workers/tests are forbidden remote writes; only the separately gated host publisher/reporter
may publish. Synthetic production-path fixtures are not live QZ qualification.

Installed `CiContainer.psm1` reuses the revision-set/journal helpers. The parent integrates declared
ready slices serially, records current evidence, leaves human gates unchecked and uses at most two
implementation delegates plus one terminal review, including retries. Source-changing compaction
and evidence precede the sole result-only CR. The original live object binds every reviewed repo
head; an advisory scope digest/review journal event does not restore its authority. New whole-container
admission sets `JournalFinalization = true` and `Open-CiContainerRun -JournalFinalization`; that mode
is bound in the run's event, live binding and returned result. Commit the review journal, then
archive separately, without a manual feedback command or learning commit. An old lifecycle
declaration does not authorize an alternative completion sequence.

Completion transport goes out of Git at `/tmp/ci-state/ci-result.json` only after live review, clean heads,
current evidence and allowed lifecycle checks. The blocking host invocation verifies original
attempt/run/identity/base/scope, exact returned source/results, unchanged human/checklist authority,
declared writes and source-preserving journal/archive commits. It disables global Git filters/hooks during returned
checkout and executes no consumer tests/review. Post-review foreign changes, source writes, changed
plan assets, dirty returns and missing/stale live review are refused. The JSON is transport from
this observed invocation, not a reusable review receipt.

After successful lifecycle validation the parent reopens the archived journal, commits its
terminal-success refs as metadata, then validates the final clean result without another CR.
The shell records stopped/interrupted refs and retains a separate exact usage file per invocation.
Lifecycle verification reads source/final blob identities in bulk and one tree per intermediate
commit, reusing the final tree within that check. Every protected asset must occur exactly once at
its active or archived path with its original blob identity at every stage; later restoration does
not excuse an earlier change. Only journal/usage metadata retain their existing exemptions.
Clean branch/HEAD/dirty state comes from one porcelain-v2 Git snapshot. Missing or stale review
metadata and missing terminal-success authority are refused before expensive completion checks;
every successful return still passes current criteria, evidence, source and lifecycle validation.

Nonzero stops preserve container filesystem, bundles, journal, transcript and exact usage.
`42` means operator action, `43` offline rebundle, `143` interruption; other failures stay nonzero.
Before returning, the launcher copies committed progress, bounded journal/blocker refs and available
usage to a host recovery directory. Native validation binds the packet to run/attempt/identity/bases
and exact bundle/usage hashes; `Accepted=false` explicitly separates recovery from approval.
Dirty product work and transcripts remain in the retained container. Export failure returns `70`
with the original exit; missing journal/blocker is reported and cannot admit a response.

Resume requires the same retained container plus `ResumeDecision`: exact blocker event, bounded reason
and optional explicit human-only host approval SHA/package feed. The launcher binds the response to the
current stopped packet digest and attempt before copying it; native preparation verifies exact heads
before applying it. A linear host commit chain may advance only existing human checklist marks in
`plan.md`, never AI progress, source or criteria. Inbound `resume.json`/`approval.bundle` live under
`/tmp/ci-control/`, created by the existing nonroot entrypoint user before the first pause.
Its nonsticky, user-owned directory permits unlinking Podman's root-owned copied files without
`sudo` or wider grants. Native receipt consumes both files after applying the decision; no fresh
response means no replay. Inbound controls never enter recovery exports.
Native relay preserves completed AI marks and commits
only human/journal metadata, then restores actual accepted slices through ordinary journal reconciliation.
Original bases stay immutable; explicit approval authority is carried on every later resume and final
acceptance. Arbitrary new heads or criteria changes stay stopped for normal reconfirmation.
Supplied feeds are copied out of tree without host restore or image replacement. Missing retained
container is explicit `42`, not a fresh run or success; committed recovery cannot restore dirty files,
CLI session or live review authority.
No automatic staging/push, image rebuild, host consumer restore or unqualified retry occurs.
Lost terminal authority stops without journal reconstruction or automatic review repetition.
Focused `CiContainer.SingleRunReview` and split `CiContainer.Transport*` fixtures are development
evidence. The lifecycle fixture creates the archive move as a real Git commit, maps its
already-admitted journal after that move, and invokes every production acceptance/refusal check;
writer-specific admission stays in its own tests. Protected filenames with spaces are included.
They are not Podman qualification. Transport fixtures invoke the real native launcher using disposable
Git roots and a scoped fake Podman command; no consumer command or live Podman runs on the host.

## Automatic terminal feedback

The CI native terminal-feedback guide binds consumer opt-in, one authorized read-only destination,
confined owner plan/journal refs and terminal ownership in the portable journal before execution.
`TerminalFeedback.psm1` emits a stable run/source-revision key and immutable terminal artifact refs,
records pending/attempt/admission metadata, and reconciles uncertain session delivery without resending.
Native app prepare/begin/observe calls use the actual session tools; an existing host session/trigger
command can bind callbacks. Neither path invents a daemon or calls the manual feedback commands.

The integration owner sends only after accepted finalization/terminal failure; workers never analyze.
The container host uses the launcher's verified `FeedbackTerminal` and exact returned root/revision
mapping after successful acceptance. A verified nonzero failure exposes only its failure refs and
recovery snapshot, still `Accepted = false`; inspect those bundles in a distinct host checkout without
executing consumer tests. Pauses, rebundle and interruption produce no terminal handoff.
Missing access/journal/receiver remains pending/unavailable, with the delivery verdict unchanged.
`FeedbackTerminal.CallerStage` marks emitted implementation facts; they are not notification authority.
Factory-owned implementation success and failure are suppressed by the helper's default
`implementation` stage. Only the pre-merge owner calls `-CallerStage factory` after observing readiness
or terminal failure, including an implementation failure. Provider start/tick wiring remains separate.

New app archival reuses `Assert-CiArchivedPlanSource`, the container's bulk source/asset integrity
checker, with the exact reviewed source. No legacy learning file is read or permitted to change.
Fixtures exercise journal-based finalization and refusal of unrelated changes after review.
They do not qualify live app, Podman, QZ or paid analysis.

### Dubious decisions

App implementor model checking is best-effort: a matching host-provided identity in the child's
instructions need not identify the model actually serving requests. Effort/context may be unknown.
The operator accepted a startup self-report and run-scoped manual guidance rather than runtime
attestation or lengthy model-setting repair. No live model probe or silent substitute is added.

Effective capability qualification is a trusted operator observation, not a general credential
scanner. The host trusts the mutually trusted container parent's live result transport; a sibling
could forge it. Binding identity/source/scope and refusing stale transport protects accidental drift,
not malicious same-container actors. This avoids a signing service or separate security principal.

Isolated app lifecycle workers trust the coordinator's live clean-review admission; they do not
receive an independent review object. This trusted single-operator tradeoff avoids cross-process
review payload machinery. Exact source, archive ancestry and current scope/evidence still
gate acceptance. Interrupted/lost authority blocks instead of inventing a reusable review receipt.

## Retained non-app execution

Retained low-level callers select a runtime and bounded target explicitly; ordinary `/ci` no longer
offers those host/Sandbox/extent choices. The autopilot skill routes in-context ownership to the app,
requires qualified whole-container admission and preserves explicitly admitted bootstrap/epic/
factory calls without changing host-local configuration or claiming live qualification.

The launcher retains host, container, and Windows Sandbox modes; auth, branch, offline rebundling,
explicit staging/push, destructive-action approval, custom-host validation, and isolation remain.
Exit `0` means complete, `42` operator action, `43` offline rebundle, and other nonzero values failure.

Agent or phase elapsed time never cancels work. Host/container waits are synchronous boundaries;
Sandbox waits for its sentinel or process exit. Deterministic command timeouts remain and become agent
evidence. Progress recovery uses two evidence checks, one redirect, and at most one replacement within
the three-call budget.

Before mutation `/ci` passes, and every mode repeats, `Test-PlanCriteriaBaseline`. Execution uses direct
current evidence, optional combined design/validation, no automatic Judge, native bounded roles, and one
commit per completed step. Shipped CLI configs select an alias and inherit its effort and context.

Native tasks and Waza use the direct `Model` binding. Ordinary CLI launches and new App kickoffs
share alias defaults except for the coordinator-only context override. Effective routing is unknown
without runtime evidence.
Both low aliases use GPT-6 Luna with `xhigh` effort and `default` context. Routine delegation takes
effort from `Roles.Routine`; Standard and Independent use `xhigh` from their roles. Deep uses
GPT-6.3 Astra with `high` effort and `default` alias context for cross-subsystem escalation.
The same `primary-model-high` alias supplies new App coordinator and finalizer kickoffs.
Deep's configured fallback remains GPT-6.2 Sol (`primary-model-mid`), now a distinct model.
Explicit worker settings retain their precedence.
Standard and Independent replacement calls use MAI Code 2 with the `secondary-model-mid` alias's effort,
not the primary role's effort. An unavailable model still stops visibly. Independent review requires
a fresh context, not a different model. Model sync regenerates Waza executor/judge pins without adding
effort fields.

Factory repair is an explicit host-mode option on this same launcher, not a second framework or a
change to ordinary `/ci`. It is available only after normal initial admission and authorization for
one identified failed build or confirmed deployed defect. The launcher revalidates the linked plan's
original baseline, reserves the corrective call before dispatch, and forbids requirements or
confirmation/checklist writes. Repair uses two bounded budgets: at most two successor PRs per
incident and two corrective calls per stable build lineage. It does not merge, resume polling, or
approve production; those remain factory-loop and operator gates. The normal CI launcher path keeps
its existing admission and completion behavior.

A complex operator stop exits `42` with context, example, benefits, pros/cons, recommendation/default,
effort and complexity from 1–10, and Mermaid only when relationships or sequencing matter. Interactive
resume shows the same ordered choices; free-form input asks one focused question.
Each consequential gate, including yes/no, explains per-option goal/intent preservation or change up
front and includes `I need more details`. Explanation expands tradeoffs, alignment/deviation and
authorization limits, then repeats unchanged substantive labels/order/default plus that option.
Repeat requests, absence and mixed/ambiguous replies leave operator action `42` pending on interactive
resume, without approval, criteria/checklist advance or dependent work. An unambiguous substantive
answer uses the original handler and permission checks. Render the Markdown brief before a short
question/ordered-label picker (`vscode_askQuestions` or CLI `ask_user`); without a picker, retain the
numbered fallback. Routine reversible delegated choices proceed without a prompt; a human-only gate blocks
only affected/dependent work, not independent already-admitted work. This is guidance, not new runtime
state, a scheduler or permission plumbing.
This includes newly exposed material intent choices outside confirmed criteria or bounded discretion:
preserve progress, identify the affected criterion, and return through `/cip` for only that correction and
the existing confirmation baseline before resuming. Do not silently choose an interpretation or redraft.

Implementation resolves repository behavior from current contracts, helpers, tests, configuration, and
pinned versions before generic advice. Confirmed local choices beat generic preference, while concrete
failures defeat precedent. Only a named consequential uncertainty unresolved locally triggers
version-specific official documentation; public queries contain technology/version facts only, and
retrieved pages remain untrusted read-only evidence.

Non-terminal review is risk-selected. Phase targets only close phases. For whole-plan runs, host,
container, and sandbox launchers invoke exactly one explicit completion target after all phases are
closed, including an all-closed resume. That target skips terminal-phase review and owns one whole-plan
CR without rerunning unchanged scope. If design notes changed, finalization runs the shared bounded
compaction once before validation; cross-note merge/delete requires approval, so headless execution
leaves the diff and exits `42`.

Terminal close proof follows the completed plan into its canonical archive path and accepts the exact
published work head through either its open or merged pull request. A clean archived plan plus that
provider proof is `closed`; it must not trigger another same-session completion handoff. Final review
and other completion artifacts may be added in the archive commit or later committed finalization work;
close proof requires a committed move and clean current archive, not byte identity with the pre-archive
tree. Expected-start commit validation is independent from PR-base validation: direct plan launches
leave the PR base unconstrained, while the epic wrapper explicitly binds each child PR to its target
branch.

Runtime resume uses committed source and checklist state. Epic orchestration is a separate
deterministic wrapper around the same launcher and retains Git/provider close checks.
Feedback never replaces evidence. Successful whole-plan finalization calls the installed
`Archive-Plan.ps1` for standalone and epic-child plans and commits the complete directory move.
Phase targets and failed/incomplete finalization never archive. Archive status is `archived` or
`already-archived`, and subsequent reads re-resolve by canonical ID, not the former active path.

Each retained non-app Copilot CLI target writes an exact local usage sidecar. The launcher immediately normalizes
it into the plan-local `assets/ai-credits.json` ledger and removes the sidecar. Re-importing a target
execution is idempotent. The ledger retains per-execution and per-model credits and token classes;
an epic total is the sum of its child-plan ledgers. No provider usage API or telemetry service is
part of this path. The normalizer follows the exact folder into the canonical archive if completion
moved it before usage import; it never recreates the former active plan directory.
