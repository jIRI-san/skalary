# One implementor per local App run

Use this route for fresh App In-context single-repository `/ci` with a local implementation finish,
including an explicitly admitted single-plan `/unattended` using that finish. The current planning or
coordinating session owns the run and its integration branch. It does not write product code.
Interactive and App Autopilot use the same route; Autopilot makes reversible in-bounds decisions
without asking. Neither mode approves human work, changes confirmed intent, or grants external
effects. Keep separate admitted and retained routes on their original contracts.

## Start or reuse

Resolve the confirmed plan, exact criteria baseline, current integration branch/HEAD, and next
dependency-ready AI step using existing `/ci` helpers, including `Get-PhaseExecutionState.ps1
-DependencyReady` for plan and phase admission. Report an already complete plan or a real
blocker without creating a worker. For a fresh run, name the first runnable outcome and narrow
acceptance check and declare its write paths. For a Skalary publisher assignment, apply
[publisher write scope](./app-coordinator.md#publisher-write-scope) before creating the first
worker or assigning another step to the existing one. Create one local native `create_session`
worktree, coordinated with this owner, from that admitted branch, with a setup-only first turn and
no plan assignment. Request interactive mode and the admitted App `Implementor` alias profile
using the App guide's
[local session kickoff](./app-coordinator.md#local-session-kickoff).
Pass the profile's context in `kickoff.context_tier`, even when it is `"default"`.
Keep this coordinator's settings unchanged. Always complete the
[model settings handshake](#model-settings-handshake) before assigning work.
The first assignment calls it **App CI plan implementor** and binds this plan, owner, criteria,
expected starting commit, write scope and first outcome. Do not invoke coordinator `/ci` inside it.

Every CI run, including ordinary local App work, attempts an owner journal as a best-effort
operational log. Reuse `New-CiRevisionSet` and `Open-CiCoordinationJournal` when their current
declaration is available; use the existing
[journal lifecycle](./app-coordinator.md#portable-coordination-journal) helpers, not a second schema.
Collect the actual runtime identity as described there; unknown version observations remain advisory.
Declare step slices for the single reusable implementor, not additional workers or a new finish.
Only the coordinator writes the journal. Journal creation, append, repair or a journal-only commit
is not a dispatch or acceptance prerequisite. If a logging helper fails, warn with the actual error,
preserve existing bytes, and continue from inspected current facts. Never overwrite a damaged log
or fabricate missed events. Do not add a runtime-awareness prompt to this ordinary route.

Use the actual returned session ID and Git worktree/branch, not the title. Record the run identity,
implementor binding, and current assignment/base in the owner journal using metadata-only
`Add-CiJournalEvent` references to the actual session and commits. Record dispatch, material
redirection/blockers, verified integration and the actual terminal outcome. Keep classified
branch choices in the existing `assets/unattended-decissions.md` record and reference it from the
journal; do not duplicate disposition authority. Use native completion notifications
or a material result/blocker message, not a poll loop. Creation or message delivery alone is not
execution; inspect actual session and Git state before assigning or accepting work. Reuse this same
session and worktree for subsequent steps and resumes. If creation or execution is uncertain,
inspect the known session/branch without resending blindly. If the session is lost, preserve its
worktree and commits and recover the same worker if supported; otherwise report the blocker.
Do not silently replace it or fall back to another runtime.

### Model settings handshake

For every fresh ordinary App implementor, use the guide's `$stageForModelCheck = $true` request.
Request the admitted model, effort and context once, best-effort. If the exposed creation schema
cannot express a field/value, omit only that unsupported setting in this setup-only request and
report the limitation. Never omit agent, ownership or source bindings. A rejected request stops
for operator guidance; do not experiment with setting strings, retry models, edit App configuration
or create replacement children. Uncertain creation requires inspection of the known session, not
another launch. CLI/container and retained coordinated routes keep their existing contracts.

The child reports its host-provided model identity, effort and context, with the source of each
observation, then ends its turn. Unknown fields stay **unknown**. It must not infer them from
the requested profile, a default, the coordinator's settings or its capabilities. Use
`send_session_message` to report to the coordinator when available; otherwise return the same
report in the startup reply for owner inspection. This is the only permitted setup tool call:
no file access, edits, commands, delegates or plan work.

Keep the expected profile independently in the owner conversation. Wait for the one-shot idle
notification, then inspect the same child with `get_session` and read its actual startup report
through available host inspection or its message. Compare model, effort and context field by field;
host-observed settings take precedence over self-report, and a conflict is a mismatch. A matching
self-report is a best-effort check, not verified runtime telemetry. If every field is reported and
matches, send the original assignment after the ordinary ownership/base/criteria checks. Missing
inspection, report or fields remain unknown; do not poll or launch a diagnostic worker.

On any mismatch or unknown, promptly show expected versus observed settings and their sources,
the waiting plan/step, and the same child's name and ID (link only a supplied App URL).
Explain self-report's limits. Use the actual context values, not picker labels: for example,
“Expected context: `default`. Observed: unknown (the App did not report it).” Distinguish an
unreported context from a launch tool that could not express the requested value; neither
establishes a mismatch. Suggest manual changes only for settings exposed by **that child's**
picker. If there is no context control, say so; do not ask the operator to select Standard or
switch to Auto/Fusion. Keep the coordinator unchanged. Render the operator question protocol
with these choices in order:

1. **I set the expected settings** - Confirms a manual change in this child. Request one fresh
   setup-only report from the same child; a still-reported mismatch returns to guidance, not a
   repair loop. If fields remain unavailable, retain the operator confirmation and label them unknown.
2. **Continue with the worker's current settings** - Accepts the displayed mismatches and unknowns
   for this implementor in this run, without changing saved defaults.
3. **Pause this run** - Leaves the same child idle, with the step unassigned.
4. **I need more details** - Explains the tradeoff without releasing the gate.

Default to **Pause this run**. A generic resume, silence, dismissal, or ambiguous/details reply
does not release the gate; preserve the pending child and return `42` when stopping for operator action.
An explicit acceptance of current settings needs no repeat question for the same observations.
This override covers kickoff preferences only: it cannot waive a model, effort or context required
by the confirmed plan, benchmark admission, permissions or source/ownership checks.
With either affirmative choice, recheck ownership, the child's idle state, the clean worktree at
the exact base and the criteria. Keep the observed settings (including unknowns), their sources
and any operator choice in the owner conversation and, when available, the existing journal.
Journal failure does not block the handshake. Send the original first assignment to the same child
via `send_session_message`; only then is it an **App CI plan implementor**.
Do not advance the checklist at this gate. Reuse this run-scoped decision on resume; new reported
drift returns to guidance, not automatic repair. An unattended owner unable to obtain a required
operator choice pauses the affected work; it never self-approves the mismatch.

## Implement and steer

The implementor is the sole product writer. Reuse its worktree, build setup, dependency cache and
test environment; restore again only when a relevant input changes or a required tool is missing.
It can use bounded native agents in place for research, diagnosis, patch drafts, or review under the existing call
budget. Do not give them separate App sessions, checkouts, setup duties, or concurrent write authority.
The implementor applies changes and runs the required checks. Keep owner focus on usable outcomes:
check in at a demonstrated slice, a material constraint or blocker, or observed drift. Do not stop
at every internal batch or demand proof for a routine next action.

Select one ready step against the current accepted base; a human or unmet dependency blocks only
affected work. Check publisher write scope before dispatching the step or sending a revised assignment.
Allow new touchpoints needed for the same agreed outcome when the coordinator verifies
they are in bounds; likely touchpoints are not acceptance requirements. If the outcome or permission
changes, preserve work and return to the owning operator gate. Do not ask the operator to resolve
ordinary implementation tradeoffs. The worker may commit recoverable code at any time without
editing `plan.md`, protected assets, or owner records. Commit before presenting a candidate for
acceptance; report its full HEAD, exact outcome/checks, and what remains. An experiment that rules
out a relevant approach is progress, not successful acceptance.

When a change affects a shared caller-visible contract, use the existing candidate handback to name
the changed guarantee, affected paths and readers/writers or alternate branches, and the exact-source
focused result. Exercise one relevant negative case through the affected entry points (for example,
replay a malformed shared record through both readers). Reuse an existing check that covers the
boundary; name the uncovered path if executable proof is missing. Static tracing can explain the
scope, not prove the behavior. Raise scope expansion with the owner before editing; internal-only
changes do not add a checklist item or proof gate.

## Accept once and continue

1. With the worker stopped at a candidate, inspect its exact HEAD, the unchanged integration base,
   actual diff, and proof. Use installed `Test-AppCiWorkerResult.ps1 -StepId <id> -WritePath <scope>
   -ExpectedStartCommit <base> -ExpectedIntegrationCommit <base> -CandidateCommit <head>` with
   the existing worker/integration roots, plan ID and criteria commit. This checks committed candidate
   facts and does not mark progress or establish acceptance. A conflicting head is recoverable, not
   authority to merge or silently rebase.
2. Verify the agreed behavior once. The implementor runs the focused command in its existing
   environment; the owner inspects the actual result bound to the candidate, not an idle state,
   success claim or saved review. Use `Invoke-DirectEvidence` for the confirmed markers. If live
   review is required, name one owner who consumes it at the exact reviewed source and scope;
   never require the other context to recreate or borrow it. For classified branches, keep the
   existing disposition rules and evaluate the selected branch with `Get-DirectPlanCompletion`
   using current `-Disposition` choices and required evidence, not mandatory saved records;
   an omission cannot release a functional dependent. Rerun proof only if a relevant input changed,
   the earlier result cannot be inspected, or required proof is still missing.
3. If the candidate passes, check both heads and ownership immediately before advancing the local
   integration branch with `git merge --ff-only <candidate-head>`. Only the coordinator marks
   that accepted AI step in `plan.md` and commits the checklist change. It cannot mark a human or
   unproved step. If integration already reached the candidate but checklist marking was interrupted,
   inspect the exact accepted result before completing the mark; don't replay the implementation.
   At the next assignment, fast-forward the same clean implementor worktree to the accepted integration
   commit. A conflict or stale binding stops the affected work without a reset or replacement.

After the owner commits the accepted AI mark, attempt an `integrate`/`success` journal event for that
declared slice. Its three ordered `commit` references are the dispatch base, the owner result commit
including the checked AI step, and the integration commit (the latter two may be the same).
Include the actual typed `evidence` references and the worker `session` reference. The candidate
alone is not the marked result. Commit the journal separately so its write is not part of the
accepted source diff. A logging failure does not undo actual integration or block the next verified
assignment. On resume, inspect actual commits, worktree/session ownership and required current proof;
usable log references can help, but unavailable history is not a gate. Never reconstruct acceptance
from a checked box, log event or conversation success claim alone.

Keep the integration branch stable during an active assignment. If it moved, preserve the
candidate and reconcile the exact local heads in the same worker before continuing; verify any
combined result against the new base. Unrelated changes do not discard proof whose relevant
inputs are unchanged. Never reuse live review authority at a different source or scope.

Hand back the usable result, exact accepted commit, focused proof and real remaining blockers.
Completion does not start a finalizer, archive, a new journal, blanket review, qualification,
or publication. Missing permission or required proof is not completion.

## Context at accepted boundaries

After acceptance and before the next assignment, consider conversation compaction when crossing a
phase boundary. Request it only when the previous work accumulated substantial investigation/debugging
context or the next outcome is substantially different; skip it when context is still small or useful
reasoning carries forward. Phase order is not a new dependency or a mandatory compaction cadence.
Keep the same implementor session, worktree and environment.

Before compaction, have the idle implementor return a short handoff in the existing conversation:
goal/non-goals, plan and protected-criteria references, exact accepted integration commit, unresolved
blockers, key discoveries and the next outcome. The coordinator checks it against current accepted
facts. Do not add a handoff file, journal prerequisite or replacement session.

When selected, the coordinator asks this same implementor to call `compact_current_context` once
before resuming implementation. The CI native plugin contributes this current-session-only tool;
the coordinator must not call its own tool expecting to compact the child. Inspect the returned
success, token/message counts and observed completion outcome; zero removal is not a claim of
reduced history, and an unobserved event remains unknown. The tool has no phase scheduler or
acceptance authority. After the call, follow the recovery instructions below.

Use native host compaction only when an exposed control supports that implementor session and its
completion can be observed. An instruction to compact, a delivered message or a slash command sent
as ordinary text does not prove native compaction. If no supported control is available, or it fails
or has an uncertain result, report that limitation and use the short handoff as a context refresh;
do not claim compaction occurred or blindly retry it. Context refresh alone does not reduce the
conversation history and does not block the next otherwise-admitted assignment.

After native compaction or a context-refresh handoff, the next assignment tells the implementor to
reread the binding plan/criteria, inspect current Git state and verify its assigned accepted base
before editing. The implementor's standing agent instructions also require recovery after any
automatic or manual conversation compaction, including mid-phase; do not wait for the next assignment.
Reload this guide, the confirmed plan and protected criteria, current assigned phase/step with
dependencies and human gates, applicable design/architecture notes, and the coordinator's current
assignment and accepted base. Inspect branch, HEAD and uncommitted changes in the assigned worktree;
distinguish accepted work from in-progress work and preserve both. If the assignment, criteria or
accepted base is missing, ambiguous or conflicts with current facts, preserve work and ask the
coordinator before affected implementation. This is instruction-driven recovery, not a guaranteed
host callback or a command to trigger compaction.

Recover from inspected current facts, not summary claims of completion, permission or acceptance.
Never compact while required live review evidence awaits acceptance: compact before
acquiring that evidence or after its owner has consumed it at the exact source and scope.
A summary cannot restore live review authority. If required live review authority was lost, stop the
affected acceptance/finalization and return to its owner; do not reconstruct it from saved reports or
automatically rerun a terminal review.

## Existing journal-free runs

Do not fabricate an original run ID, dispatches or acceptance. Inspect the accepted commits,
current assignments, criteria and proof, then continue only the already-authorized work.
Missing journal history alone does not require a new run or finalization-only re-admission.
For already-authorized archival, pass the current `-Disposition` choices and evidence directly to
`Archive-Plan.ps1`; no journal or backfilled decision file is required. Validate each choice against
the exact confirmed branch and inspectable candidate/walkthrough evidence. A checked human gate
can have its proved delivered/alternative outcome supplied; this never checks, omits or approves
human work. Missing proof, unknown active ownership or an unchecked human gate still blocks affected
work. Preserve original evidence and any existing journals unchanged.
