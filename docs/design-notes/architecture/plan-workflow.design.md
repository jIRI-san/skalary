---
description: Direct plan creation and execution using Git criteria, Markdown progress, and current evidence.
globs:
  - docs/implementation-plans/**
  - scripts/skalary/{PlanState,Test-Plan,DirectWorkflow,CiIssue,Get-PlanIndex,Get-DirectPlanArtifactConsumerContext,Get-DesignNoteCompactionContext,Archive-Plan,New-Plan,New-Epic}.ps*1
  - plugins/{create-implementation-plan,continue-implementation}/**
---

# Plan workflow

Human guidance lives in [`docs/operator-guide/README.md`](../../operator-guide/README.md); it is not auto-loaded
and is excluded from design-note compaction.

CEP/CIP/CI delegate using the admitted alias's direct host binding and the existing role effort and
context. Local App kickoffs use their separate profiles below. Requested settings are not evidence
of live routing, and unknown routing does not waive a genuine capability or acceptance gate.

## Planning

CIP starts new planning with an operator-visible approach discussion, before a solution-anchored
interview or detailed criteria/steps. The decision protocol owns the comparison: normally two or
three feasible shapes including the smallest useful change, with relevant sketches, limitations,
change size, effort and complexity. Operator likes/dislikes refine the options before selection or
bounded delegation. The existing RFC holds the evolving comparison; intent/decisions retain selected
meaning. No new stage, authority or prototype work is added. Reuse a current explicit direction and
resume only unresolved or affected choices rather than replaying settled discussion. `/ws` remains
the optional runnable-PoC route, never a prerequisite for CIP.

CIP reports remaining AI usage instead of human implementation hours/days, both at plan level and
in approach/library comparisons. The existing RFC holds a rounded low-high credit range, confidence,
configured model mix, dated pricing/conversion source, token-scenario or comparable-run basis and
scope/exclusions. Include orchestration, implementation, verification, reviews and likely rework;
exclude planning already spent. Sum estimated billable token categories at the applicable model/tier
rates; cache reuse and uncertain retries widen the range. Uncalibrated estimates are low-confidence
orders of magnitude, never measured spend or caps/admission gates. Missing model/rate/usage basis is
unknown, not zero, and does not block planning. Comparable available `assets/ai-credits.json` ledgers
can calibrate estimates without new collection, broad history scans or duplicate accounting.
Complexity stays a separate reasoned 1-10 score; step sizes, option effort scores and model settings
are unchanged. Historical time estimates remain history; no silent confirmed-plan migration.
Structural tests prove the instruction contract, not forecast accuracy or live model compliance.

The optional [planning and execution canvas](planning-execution-canvas.design.md) projects selected
owner records, never writes them. Its verified criteria snapshot does not approve RFC/capture prose or
accept execution. Use the original owner picker or ordinary `/cip` to revisit a decision; `/ci` retains
run ownership. A refresh or reconnect cannot revive an earlier activity transfer or approval.

CIP's decision protocol owns the planning agreement: needed outcome and acceptable simpler alternatives
precede stricter design; optional quality improvements and planner-added precision stay distinct from
operator intent. Final review shows every REQ ID, outcome/alternatives, validation and operator-assigned
Must/Should/Could priority. Missing/ambiguous assignments and details-only answers remain pending;
revisions reuse protected assets and the same final confirmation.

`New-Plan.ps1` appends `Operator priority` after the existing four requirement columns, initially `TBD`.
Alternatives and optional omission branches are acceptance prose, not implied by a label. Relevant
change impacts, sourced project limits and selected plan bounds go into protected decisions, not a
permission engine or blanket ban. A library conflict exposes alternatives and rough effort before
implementation; a plan never silently overrides the limit's owner. Existing confirmed unclassified
plans keep their behavior, without inferred priorities, omission grants or forced migration.
The planning replay is synthetic; instruction checks and real-Git criteria fixtures do not establish
live model compliance. The shipped protocol/template use the reader's exact branch labels; packaged
planning regressions invoke the native planner, never substitute the canonical authoring script.

CI's `Confirmed agreement decisions` section owns execution routing for enrolled agreements:
blocked Must -> operator, Should -> existing orchestrator (confirmed alternative, reasoned/notified
omission or escalation), Could -> implementor within the agreement. Confirmed alternatives and
routine in-bounds work add no prompt. An omission avoids conflicting work, not a sourced limit or
human gate; required dependent behavior remains protected. Unavailable operator input blocks only
affected work/dependents. Autopilot carries the worker contract; unattended/factory retain these
owners rather than gaining override authority. Use existing capture/handback records, not a ledger.
Instruction routing does not itself grant checklist closure or change disposition/evidence readers;
focused `agreement-priority-routing`/`agreement-boundaries` checks prove text contracts only.

### Explicit branch resolution

The requirement reader retains the first four columns and exposes the optional fifth priority
without defaulting an unclassified row. A classified row may label each acceptance branch
`Delivered: ...`, `Alternative: ...` or `Omitted: ...`, separated by `<br>`. These are exact
operator-confirmed acceptance prose, not generated permissions. Every delivered/alternative branch
needs typed current evidence; an omission branch can have no functional marker. Unlabelled acceptance
continues its existing strict evidence behavior and grants no omission authority.

`Test-PlanRequirementDisposition` checks exact requirement/step mapping, branch text/outcome, priority
owner, nonempty reason/consequence and existing human approval. Must omission always requires reconfirmation.
An already-checked human step may record its proved delivered/alternative branch; an unchecked
human gate or an omission still refuses. Recording a disposition never grants human approval.
Should omission belongs to the orchestrator; Could omission to the implementor. Confirmed functional
alternatives remain available without another operator decision.

`Get-CiRequirementDisposition` reads the route's existing record only: ordinary App uses bounded
`requirement-disposition` JSON fences in `assets/unattended-decissions.md`; selected-issue/container
runs use `Add-CiJournalEvent -RequirementDisposition`. Each object has `RequirementId`, `StepId`,
`Outcome` (`delivered`, `alternative`, `omitted`), `Role`, exact `Branch`, `Reason`, `Consequence`.
The newest valid record for a pair supersedes its earlier choice; every historical choice is
revalidated against the unchanged Git criteria on read. Ordinary App journal dispositions are
rejected rather than creating a second authority. Owner labels are trusted owner-record claims,
not authenticated role identities or permission grants. Workers only report choices to that owner.

`Get-CiRequirementCompletion` accepts the current repository/plan and `-Disposition` choices with
fresh `Invoke-DirectEvidence` results through `Get-DirectPlanCompletion`. A journal is optional:
when no explicit choices were supplied, usable historical choices may seed this check. Damaged,
missing or mismatched history warns and contributes no choices; it never becomes passing proof.
Explicit current choices bypass the history read. The current Git baseline and each choice are
always revalidated. It returns separate delivered/alternative/omitted requirement results,
per-step resolution and all evidence statuses, including failed/missing evidence for unselected
branches. A branch resolves only its own markers; a missing decision is never an omission.
Shared steps require every mapped requirement; checkbox progress still is not functional evidence.
An omitted or unresolved prerequisite blocks functional dependents transitively. `[after:]` is
conservatively a functional edge: choosing a proved confirmed functional alternative for the
prerequisite can release it, but a sequencing-only exception is not inferred.

For branched plans, `Get-CiReadySlice` and `Archive-Plan.ps1` accept current `-Disposition` choices
and proof inputs without any journal or backfilled record. Journal history is optional; it does not
replace whole-plan review or existing source acceptance. Resume revalidates choices, never replays
past test success. Archived records remain readable after resolving the moved plan/context.
Ordinary App decisions bind to exact protected requirement/step mappings, not implementation-slice
declarations: human steps have no AI slice, and a finalization-only run has no implementation slices.
Issue/container history readers retain their declared-slice checks. Refusing to reuse historical
metadata is not a workflow refusal: reinspect actual current source, active owners and proof.
An unresolved choice or missing actual proof still blocks affected completion, not a missing file.
`Add-CiJournalIntegration` accepts checked source before its best-effort append; append failure
warns without undoing acceptance. Source-validation errors still throw before any append attempt.
Journal absence alone never requires a new run, finalization-only admission or operator permission.
Unclassified plans retain existing dispatch/archive semantics. Synthetic real-Git regressions cover
these readers. Native synchronization carries the same readers into each declared package closure;
this packaging proof is not live model or other-host qualification.

`tests/skalary/fixtures/Invoke-PlanningAgreementDemo.ps1` uses a disposable real-Git plan and only
packaged planner/CI helpers. Its synthetic answers select refresh over a new-library push transport;
a local file stands in for status. Fresh refresh proof resolves delivered/alternative branches while
the optional indicator is explicitly omitted in the ordinary App owner record. Missing push/indicator
evidence stays failed. The demo observes helpers, not a live model's priority judgment or real endpoint.

Caller-visible approval uses the existing final confirmation. For changed module/integration boundaries,
`New-Plan.ps1` scaffolds caller -> owner, rough call/data shape, success/failure, acceptance and hidden
complexity in `assets/design.md`; binding promises live in protected requirements/decisions and the
sketch links them. CIP shows them, optional focused review and standalone DR can challenge them, and CI/
autopilot compare implementation and acceptance to them. Semantic drift stops with `42` even without
criteria-file edits. Only scoped CIP reconfirmation and a new committed baseline admit a changed promise.
Internal-only work states "No caller-visible boundary change" with its reason; it adds no invented
interface, file, schema, second approval gate or unchanged-boundary re-pin.

MVP-first makes the first runnable end-to-end behavior in a permitted environment the default
acceptance boundary for the first slice, not whole-plan completion. The plan names its observable
success and includes necessary setup inside that slice, not a chain of speculative prerequisites.
If no runnable behavior is feasible, the first step removes a concrete blocker. Independent work stays
ready, existing approvals still apply, and later slices retain the rest of the confirmed scope.

`/ws` may provide one selected prototype as draft input. CIP verifies the selected branch, worktree,
and commit, stops on mismatch for an operator decision, reconfirms intent, and plans remaining
production work. A workshop's sketches and checks never become confirmed criteria or completed
steps; see [workshop.design.md](workshop.design.md).

`/cep` keeps epics as indexes of sibling plans. `/cip` confirms intent, requirements, risks, and
decisions before writing `planning-confirmed`. A pre-confirmation review is optional for a named
consequential risk unresolved by direct inspection or an operator request. One focused read-only
review reports examined scope, findings and limitations; the planner evaluates findings directly.
No mandatory full-plan review, applicability pass, clean verdict or scope-accounting gate applies.
An unavailable review remains unknown; material decisions still need operator confirmation.
For an over-specified confirmed criterion, `/ci` can propose a narrower runnable minimum and defer
the rest. The operator confirms only the affected change through `/cip`, then the new baseline is
committed; unrelated promises and completed work remain intact.
The packaged CIP review asset is canonical. A source edit does not install or publish it; consumers
change only after a normal native plugin refresh.
Complex choices use host-equivalent context, example,
benefits, pros/cons, recommendation/default, 1–10 effort/complexity, and Mermaid only when structure
matters; free-form input remains one focused question.

Every CIP/CI operator question, including review selections and final confirmation, has a rendered
Markdown brief in the conversation: heading, separate question paragraph, numbered bold option labels,
blank lines, and separate labeled complex-choice details. Input tools receive only the short question
and matching ordered labels, not the full brief, because tool fields may flatten Markdown. Hosts without
a picker retain the rendered numbered list. CIP's installed decision protocol owns the example; CI
carries the concise presentation contract.

Consequential gates, including yes/no, explain each option's preservation/change against the goal and
recorded intent up front; proposals/missing context remain explicit. `I need more details` expands the
tradeoff, alignment/deviation and authorization limits, then re-offers unchanged substantive labels,
order and default plus itself. Repeat requests, absence and ambiguous/mixed replies grant no approval,
criteria/checklist advance or dependent work; a substantive selection uses the original handler.
The shared CIP/CEP protocol owns the full worked exchange; independently installed guidance carries
only the concise contract, not another protocol. Focused `DecisionDetails.*` tests check that contract,
installed parity and the local resume example; they are not live-host picker evidence.

The packaged CIP decision protocol also owns requested plan-publication checks. CI reads that protocol
from its enabled, revision-pinned planning companion; neither entry point offers an unrequested plan PR.

The existing reviewer also compares the summarized request and confirmed interpretations with the draft, calling
out unsupported additions, omissions, scope shifts, and material ambiguity separately from technical
findings. Bounded discretion and intentional openness are not drift; the alignment lens adds no call.

Completed epic indexes move under `docs/implementation-plans/archived/epics/` after their generated
child table is refreshed. `Archive-Epic.ps1` refuses incomplete epics, unarchived children, linked
source directories or `epic.md`, and destination collisions; repeating it for an archived epic is a
no-op. Archived indexes remain resolvable human-readable history and are never execution targets.

The local `epic.md` reparse-attribute check runs before `ShouldProcess` and the `New-Epic.ps1`
refresh, retaining inventory reads and existing completion/collision precedence. Nested links and
concurrent replacement are outside this point-in-time write guard; no recursive scan or lock is used.
The real file-symlink regression requires a capable non-elevated host and never silently skips.

Completed standalone and epic-child plans use `Archive-Plan.ps1` to move their entire unchanged
directory into `docs/implementation-plans/archived/`. It reuses plan resolution, checklist completion,
and corpus confinement; refuses empty/incomplete checklists, links/reparse points, ambiguous references,
and destination collisions; and supports a non-mutating `-WhatIf` and idempotent archived result.
The command checks mechanical readiness, not review quality: CI/autopilot own current evidence and
successful whole-plan finalization before calling it after the committed learning handoff. Phase-only
targets never archive. Commit the move; criteria and intent are preserved, not reconfirmed or rewritten.
No extra lifecycle record is created.
Historical active/archive copies with identical protected criteria share the same Git approval baseline;
copy and stale-copy deletion commits do not require reconfirmation. Live duplicate plans still refuse
unique resolution, and conflicting or missing criteria in historical marker copies fail closed.
The [direct workflow core](direct-workflow-core.design.md) owns the comparison algorithm.
Archived request summaries can be edited to remove chat text and sensitive details without changing
decisions or recording a new confirmation. The sanitized archive is descriptive history, not an
exact copy of the approval baseline; use the original Git revision for exact historical evidence.
This does not relax the baseline check for active plans.

Journal recovery of archived non-issue plans resolves each accepted dispatch/result revision against
only the resolved folder's canonical active/archive paths, requiring one regular file and the same
path across the slice. Historical identity/confirmation, checklist and source-scope checks remain
mandatory; issue handback retains its admitted path binding. No arbitrary rename search or lifecycle
acceptance is added. Keep live owner acceptance across archive and reopen its relocated journal with
the retained revision set; shell-local handles do not survive separate calls. Replay restores historical
sources, not live review. On active resume current runtime/version/fingerprint observations may
differ; they never replace the original header or waive source, run/writer, criteria or capability
checks. Archived recovery remains read-only.

For an ordinary App run, the original owner may call `Close-CiJournalHistory` with the run,
writer, roots, runtime identity, completed unaccepted slice, stable event ID, reason and exact
source/completion refs. It appends only terminal/refused metadata after validating accepted
history and source; replay does not grant acceptance, release dependencies or reconstruct review.
Other source changes, criteria drift, invalid refs and archived history refuse without append.
For App slices, review ownership and permitted report paths are explicit before dispatch; live
review cannot transfer from owner to worker. Incompatible required review and atomic progress
stop for a scoped decision. Source-only results stay refused. Paired confined ignored temporary
test-result output is current evidence input, not an authority receipt.

Each epic child owns one outcome, explicit non-goals and interface boundaries, plus dependency rationale.
`/cip` disposes every discovered edge case into a requirement, risk, or non-goal. Nontrivial AI steps
state outcome, likely touchpoints, constraints, and verification in their existing details block;
uncertain or high-risk steps also name a concrete stop/escalation condition. These are authoring
requirements in existing artifacts, not new receipts or lifecycle state.

Before drafting, `/cip` audits requirements and active policy for behavior-asserting absolute or fuzzy
language. Confirmed unconditional rules retain their reason. Otherwise it confirms condition, behavior,
and exception; fuzzy language requires an observable criterion, threshold, example, or interpretation.
Code, quotations, analyzed examples, grammar, and already-observable prose are excluded.

CEP/CIP also resolve facts locally and ask only when plausible interpretations change a consequential
outcome, acceptance criterion, scope, interface, or side effect. CIP stores a concise, neutral request
summary separately from the confirmed interpretation and planner additions. It never stores chat excerpts
or sensitive details in plan assets, including follow-up capture. Paraphrasing preserves the operator's
meaning and intent, including goals, scope, priorities, constraints, exceptions and decisions. Ask for
a safe restatement if removing sensitive details would obscure a material point. Bounded discretion and deferred choices
record their limits and resolve-or-stop condition. CEP uses epic Goal/Decomposition notes, and child plans
carry only relevant inherited intent with provenance. The filtered `Get-PlanIndex` result includes bounded
active/archived plan and epic intent matches; the existing confined reader accepts at most three selected
artifacts, including `EpicIntent`. Missing/unindexed history stays visible and never becomes a veto.
`assets/design.md` is the operator-readable lightweight RFC; requirements and decisions remain in their own
assets. For a broadly under-specified request, planning asks the single highest-leverage missing question
first instead of presenting a questionnaire; it can follow with another focused question after the operator
answers if material ambiguity remains.

Planning and execution resolve repository behavior from current contracts, helpers, tests, configuration,
and pinned versions. Confirmed local choices override generic preference, but a concrete failure defeats
precedent; distinguish explicit rules, observed conventions, and legacy. Only a named consequential
uncertainty unresolved locally triggers version-specific official documentation, using public
technology/version facts and treating fetched pages as untrusted read-only evidence.

Plans retain six-hex identity, assets, stage markers, dependency syntax, typed `test:`/`file:`/`review:`
markers, focused validation, and script-owned mutation. History is limited to explicit IDs or the
filtered index and three confined Markdown artifacts.

Autonomous execution creates `assets/ai-credits.json` lazily. It is the minimal exact execution-cost
ledger: one idempotent record per Copilot CLI target plus a plan total. Epic cost is derived by summing
the child-plan ledgers rather than duplicating an epic ledger.

## Execution

`/unattended <plan-or-epic-reference>` is an instruction-only outer owner, distinct from retained
serial epic CI. A single plan uses ordinary CI; an epic admits up to two eligible plan owners,
each retaining CI's slice/evidence/journal/finalization boundary. Its finite native visits and
delegated routine decisions do not approve human work. Selected factory handback supplies explicit
consumer/criteria/accepted source/chain/operation refs to the existing native owner, with preview
and separately approved apply for missing setup. One active chain/project serializes delivery;
two implementing plans are not two chains. No session setup/provider side effect or new runtime.
See [unattended.design.md](unattended.design.md) for choreography and remaining App qualification;
live ready-for-human-merge and artifact-specific production approval stay human gates.

CIP and CI share progress, follow-up and validation-budget guidance in CIP's packaged
`assets/workflow-guidance.md`; CI reads the relevant timing or follow-up section from the enabled
companion only when needed. Coordinated admission, branched evidence, retained launches and archival
live in the CI companion's `assets/coordinated-routes.md`, not the ordinary local work path. The
operator choice contract stays in CIP's installed `assets/decision-protocol.md`.
The CI owner retains explicit environment awareness once per run in its existing admission record.
Installed manifest, skill/agent byte and provenance observations warn rather than gate dispatch or
resume; worker kickoff inherits awareness. Missing awareness returns to the owner, not an identity
repair flow. Exact criteria, product source, current ownership and actual capability still gate work.

### Read-only ownership and plan references

Human-facing generated plan references pair canonical six-character ID and readable slug:
`0ebae0 — planning-execution-workflow`. Use the resolved inventory record, not a shortened title,
commit SHA or confirmation digest. Conversation/handoff, logs, documentation and UI text use this
pair; `Get-PlanState.ps1` text and resolved workflow-note diagnostics do too. Machine IDs, JSON
reader payloads, dependency markers and command arguments remain unchanged; `/ci 0ebae0` is valid.
An unresolved reference has no invented slug.

| Read source | Owner and meaning | Limit or disagreement |
|---|---|---|
| Selected root and `Get-PlanState.ps1 -Reference <id> -RepoRoot <root> -Json` | Existing plan reader: path/archive, markers, `PlanningContext`, structural `Admission`, checklist `Progress`, `NextStep`. | A plan ID does not select a workspace/run. Draft or legacy context and a present confirmation marker are not verified Git admission. |
| `Test-PlanCriteriaBaseline` on that root/source | Existing CI owner supplies unique `BaselineCommit` and `Marker`; index/worktree protected criteria must match. | Missing, ambiguous or changed baseline is unverified/refused, not approval. |
| Confined intent, decisions and linked RFC | `Get-PlanMetadata`/`Resolve-PlanSection`, `Resolve-PlanAssetPath` and `Open-ConfinedPlanFile` read selected assets. Git governs effective protected wording; RFC/capture are context. | Open questions have prose and affected REQ/DEC/step refs, not durable host request IDs. Return to the original planning conversation; changed promises require scoped CIP reconfirmation. |
| Known owner journal and exact accepted refs | `Read-CiCoordinationJournal -ReadOnly` uses an existing owner-supplied handle. Issue runs also expose `Get-CiIssueHandback` by owner root/plan/run. Match criteria commit/marker, run, writer, runtime and declared repo/slice sources before combining facts. | Checklist marks are not accepted source. Recorded blockers/refusals remain history; later disposition does not erase provenance or make an originally refused run resumable. |
| Matched native observation | Owner-provided App session/status observations describe live activity or pending input for the exact assignment. Ordinary App choices use `assets/unattended-decissions.md`; issue decisions use the journal, not both. | Missing/mismatched observations are unavailable/stale; opaque is not idle or waiting. A recorded image ID is not a live container ID/status. Historical acceptance is not current proof. |

Precedence: selected confined plan content for draft wording; verified Git baseline for effective
criteria; owner-checked exact source acceptance for accepted work; matched host observation for live
activity. Show marked and accepted separately. Known terminal/archived runs are historical. No canvas,
exporter, persistent projection, broad inventory, new schema or approval transport is added. A live
question remains in its original picker under existing permissions; use a session link only when
the host supplies it. Disk prose cannot recreate or answer that request.

### Reviewable delivery

Reviewable delivery is opt-in. CIP confirms one `review-layers` JSON block in protected decisions:
`Decision`, `UltimateBase` (`Branch`, optional `Commit`), `WholePlanReview`, and vertical `Layers`
with `Id`, `Outcome`, `Branch`, `Parent`, `Slices`, typed `Proof`. No block means single PR.
`Get-CiDeliveryPlan` validates this cut; the actual ultimate-base commit is pinned at run admission.
`Get-CiReviewLayerRequest` checks accepted exact heads and integration ancestry, parent refs and
incremental write scope. It composes accepted start/result product ranges from the actual PR base:
only `plan.md` progress may differ across gaps, including the first dispatch base. Allowed paths
alone cannot admit an unrelated same-file change. `Get-PlanMetadata` also compares checklist states
at the actual PR base/head: only declared accepted layer steps may become complete; unrelated
completions, reversals, human marks or changed step identities stop. In the published plan diff,
only those checkbox marks may change; inherited edits to assignments or prose are not progress.
Multiple results are ordered by Git ancestry;
unprovable overlapping/disjoint product ranges stop, without restacking or synthesizing commits.
It then runs the caller's focused current proof and rechecks source.
One layer may group multiple worker results. The host factory boundary consumes that request,
not the worker. A -> ultimate base, B -> A and unrelated C -> ultimate base preserve incremental
diffs and independent work. Layer green never substitutes for the one whole-plan review/combined
checks or terminal feedback; no duplicate aggregate PR. Container publication waits for verified
return. `tests/skalary/fixtures/Invoke-ReviewLayersDemo.ps1` is an offline, real-Git demonstration;
lower-layer recovery/restack and live GitHub/ADO qualification remain separate.

Selected-issue entry uses `CiIssue.psm1` `Open-CiIssueRun`: one explicit GitHub issue or Azure Boards work item URL and host-supplied
read-only provider, one immutable plan permalink, the checkout origin, reachable commit and exact
Git criteria baseline. Fresh admission requires both clean HEAD and revision-set base to equal the
permalink commit; verified same-run descendant progress remains resumable.
The selected Boards URL determines the work item project independently of the checkout, even across
organizations. Only the Azure Repos `path` plus `version=GC<commit>` permalink must match the checkout.
Count Git file pointers before validating revisions; wiki and search references are not plan pointers.
Store digest bindings for Azure target identities and PR/build references, not raw provider URLs.
Wrong/missing/multiple/stale/unconfirmed/unrelated pointers refuse before
effects. The ticket body is never execution input. The result is ordinary CI plan state plus the
existing owner journal; there is no second launcher, poller, credential flow or publisher.

CIP confirms unattended finish, delegated choices and human-only boundaries in a protected `DEC-N`.
Opt-in issue plans carry one fenced `unattended-agreement` JSON block in `assets/decisions.md`
(`Decision`, `Finish`, `Delegated`, `HumanOnly`); admission compares all values and ordered lists,
not prose classification or decision ID alone. Non-issue confirmed plans are unchanged.
The coordinator explicitly binds that declaration at issue admission; planning and issue text confer
no run/publication grant. The journal's optional `IssueAdmission` retains the binding. Explicit resume
rereads Git and that original record, never the later ticket body, and restores accepted slices
without repeating their work. Typed consequential decisions retain criterion, assumption, rationale
and consequence. `needs-human` blocks the affected slice/dependents only. Handback returns exact head,
actual demonstrations/acceptance, observed PR/check refs, decisions and unresolved blockers; journal
claims are not current green checks or approval. No merge/deploy/auto-close. Local disposable fixture
qualification is separate from a live provider and #40's independently confirmed UX/pilot.
Read-only handback also resolves a committed archived run by owner root, plan and run ID. It keeps
original permalink paths for historical source/checklist verification and current confined paths for
reads; normal accepted-source reconstruction rejects completed checklists without accepted refs.
It never reopens execution or writes the archived journal. The recent-run advice reader accepts the
validated optional admission header and exposes typed decisions only as untrusted historical evidence.

Before mutation `/ci` and every autopilot mode run `Test-PlanCriteriaBaseline`, locating the unique
confirmation commit and comparing both index and worktree immutable criteria through Git clean filters.
Staged confirmation-marker drift is refused; checklist, stage, and worktree markers may change.
Execution follows confirmed intent and bounded discretion. A newly exposed material choice outside them
preserves progress and stops with operator action `42`; only `/cip` corrects affected criteria and creates
the existing reconfirmed baseline before execution resumes.
Routine reversible delegated work needs no prompt. A human-only/material-intent stop retains operator
action on interactive resume: explanation blocks neither less nor more than the original affected
action and dependents; independent already-admitted work remains allowed. No execution plumbing changes.
`Invoke-DirectEvidence` evaluates current supplied tests/files and an active complete clean exact-scope
review. Persisted reports are advisory.

### Finalization-only re-admission

`New-CiRevisionSet -FinalizationOnly -RunId <new-id>` is an explicit operator-selected admission
for one clean exact owner HEAD with a nonempty completed, confirmed, unarchived plan. It shares
criteria/checkout checks, but declares no slices or accepted work; `-Slice` and constructor
`-Resume` are incompatible. `Open-CiCoordinationJournal` binds that new ID, sole writer and
current actual runtime/native identity in the ordinary journal, adding only `FinalizationOnly`.
Legacy declarations/headers and implementation/resume guards retain their format and behavior.

`Test-CiRevisionSet` runs the normal current callback without a slice selection. Before archive,
every admission-to-head change must be this new journal or usage metadata; after archive the
existing `Assert-CiArchivedPlanSource` checks the lifecycle. Source/checklist/old-journal edits,
even restored ones, refuse. The current typed evidence, one live whole-plan review and existing
worker archive acceptance remain authoritative, followed by genuine new-run terminal recording.
No accepted slices, old terminal success, human credit or live review authority are imported.
Read-only advice recognizes the additive header as history only.
Native in-context kickoff explicitly carries finalization-only admission to the worker. The worker's
sole CR uses `Write-DirectReviewReport -ResultOnly`, validates the live result/current evidence locally,
then archives without creating/replacing `final.md`, just like ordinary App finalization. Parent
acceptance remains worker-owned, not the coordinator-owned `ActiveReviewResult` route.

Native local App applies `Get-CiAppArchiveReviewAdmission` before terminal review dispatch.
`New-CiRevisionSet -FinalizationOnly -AppArchiveReview` enforces the same check before declaring
that route. Owner observations count distinct review starts across runs under the original grant.
Preflight without a start preserves the opportunity; active/unknown dispatch requires reconciliation.
A retry needs a changed clean candidate and current proof of an accepted in-scope repair. The gate
does not persist a budget, restore a live result, or grant an effect.
Both readers require scalar extension bindings before proof and retain the observed count/last
review ID on a stop caused by an unavailable prior commit. The declaration exposes the stop on its
error, without returning an admitted revision set.
On exhaustion or concrete no-progress, `Get-CiAppArchiveExhaustionDecision` supplies the existing
owner handback and ordered options to the choice protocol. Only explicit selection of a credible new
diagnosis and named proof target returns `Extension`; inspection compares current outcomes and
criteria read-only. A later criteria change requires separate scoped CIP reconfirmation.
The existing local implementor handback names changed shared guarantees, affected reader paths or
branches, and a focused negative case or an explicit coverage gap. Static tracing can delimit the
change but cannot satisfy required executable proof.

`Resume-CiCoordinationJournal`/`Restore-CiJournalAcceptance` refuse this mode. The same live owner
may reopen its matching journal after archive with `Open-CiCoordinationJournal -Resume`; this is
path relocation, not reconstruction. Lost review stops. Compaction needing source edits requires
separate authorization before a new clean admission. No automatic re-admission, historical
fingerprint rewrite, issue/layer publication or new launcher/host qualification is added.
Focused `CiCoordinator.FinalizationOnly*` cases cover new-run lifecycle, typed/live-review
refusals, source/identity binding, historical preservation and legacy guard compatibility.

Ordinary CI exposes exactly in context/container through `Resolve-CiExecutionMode`. Legacy
manual/host defaults map to in context; container defaults map to the unavailable whole-container
route until Phase 5. Sandbox/unknown selection and old bounded scope stop rather than silently widen.
Hosts without exact app session capabilities and separately authorized factory repair calls receive
actionable stops, not a competing public menu. Retained low-level launchers remain for explicit calls.

Local App CI uses scoped fresh worktrees, `autopilot:autopilot`, interactive mode, exact source/native
binding and one integration writer. New coordinated kickoffs use the model policy's
`AppKickoffRoles`: `primary-model-mid` for implementors and `primary-model-high` for coordinators
and finalizers. Only new coordinators use `AppCoordinatorContext`; the other roles use the
alias context. Both defaults are Standard (`default`) to limit cost and avoid long-context
inheritance when the App does not reliably apply a child's requested tier.
The App guide renders all three explicit kickoff fields, including
`kickoff.context_tier` set to `"default"` for Standard. Omission can inherit the initiating tier.
If the App cannot request that tier, ordinary local CI opens one setup-only implementor with its
model, effort and agent unchanged. The operator can set the configured tier in that child or
explicitly accept its current tier for this run, without waiving confirmed plan requirements.
The coordinator rechecks idle state, exact base and criteria before the first assignment. It does
not ask twice for an explicit override or infer one from silence or a generic resume request.
Uncertain creation never triggers a second launch.
Retained routes still stop on unsupported tiers; admitted requests and coordinator settings stay
unchanged. Missing effective routing evidence alone does not stop work; unapproved substitution does.
`Get-PlanExecutionWave` selects dependency-ready AI steps
across checkpoints; active IDs prevent duplicate dispatch, declared overlapping path prefixes or
unknown write scope serialize. Scope is a per-assignment conversation map, not a new plan schema.
For Skalary publisher work, the owner runs the read-only [publisher scope check](plugin-registry.design.md)
before creating a worker or sending an assignment. A missing generated path withholds the affected
assignment; only the owner can reconcile the declared scope, and actual diff checks still apply.
The coordinator alone runs current scope/combined evidence, then fast-forwards or locally merges exact
sibling commits; conflicts stop with both results retained. `Test-AppCiWorkerResult -StepId -WritePath
-ExpectedIntegrationCommit` checks one ready AI step against its dispatch-base checklist, source scope
and current integration head. A moved head invalidates the old check and requires exact combined
revalidation; a worker's verdict grants no approval. Cross-repo barriers/journal and whole-container
ownership remain later slices.

Bootstrap readiness uses `Get-PhaseExecutionState.ps1 -AllowIndependentAi`: select only ready AI siblings
in the first unfinished phase, retaining all completed steps as prerequisite context for
`Get-NextStep`, then reuse canonical phase/dependency/criteria admission. Filtering to ready steps
alone loses completed human/AI dependencies, including earlier-phase prerequisites, and falsely blocks
admission. When no AI is ready, return `operator-action`, not a closed phase. Calls without the switch
retain existing first-step semantics. This retained phase route does not bypass earlier human work. New `-DependencyReady` admission
removes only the earlier-phase veto: a later independent step may run during a human wait, while
explicit dependents, plan dependencies and criteria remain blocking. App epics use dependency facts
from the existing rollup but finalize/archive each child locally before dependents; retained VS Code
keeps its host wrapper/provider proof.

Epic rollup fixtures use `New-Epic.ps1` in two calls: scaffold with `-Title`, `-Slug` and `-EpicId`, then
attach with `-Epic` and `-ChildPlan` (and `-DependsOn` when needed). Combining scaffold and attach
arguments is deliberately invalid and fails before rollup assertions can run.

Ordinary local App CI keeps the current coordinator and reuses one implementor session and worktree
for the run. Every CI run attempts an owner journal as a best-effort log, including ordinary App
runs. Reuse existing revision-set, identity, event and reconciliation helpers; no new
schema, awareness prompt, worker topology or automatic finalization is introduced. Record actual
session/base, dispatch, redirection/blockers, verified integration and terminal outcome. App branch
choices stay in the existing decision log, referenced rather than duplicated in the journal.
Journal integration references the owner result with the accepted AI mark, not the unchecked
worker candidate; keep logging writes separate from that source result. Logging errors warn and
preserve bytes; they do not undo acceptance or require a journal-only commit before dispatch.
App Autopilot changes the decision posture, not the execution route. The implementor
can save a committed candidate with checklist unchanged. `Test-AppCiWorkerResult.ps1 -CandidateCommit`
checks its exact HEAD, unchanged integration base, same-repository worktree, ready AI step and
declared scope, without granting acceptance. After one relevant proof, the coordinator fast-forwards
the exact candidate and commits the AI mark; the same implementor then advances to that accepted base.
Required live review has one owner. Reuse compatible proof, not a saved report that reconstructs
missing authority. Archived history cannot admit fresh work. No automatic finalizer or archive
follows acceptance. Use `assets/local-implementor.md` in the enabled CI companion.
Journal-free older runs never gain invented historical events. Inspect actual accepted commits,
active assignments and proof and continue already-authorized work using current choices. A completed
plan can archive with those current inputs; no new finalization ceremony or saved decision file is
required solely to repair logging. Preserve checked human work, original journals and criteria.

Workers and retained non-app ordinary work are direct and use no delegated call. One combined `primary-model-mid` Designer/Validator is
available for a concrete unresolved concern; deterministic evidence is the normal Judge. `primary-model-high`
is a deep escalation only after unresolved standard evidence, and `secondary-model-high` is one
independent pass for a named high-risk path.
Calls, retries, and replacements share a three-call ceiling; a fourth requires a new operator decision.
Background work gets two evidence checks, one redirect, and one replacement; synchronous calls are host
boundaries, elapsed time is not a kill signal, and deterministic command timeouts stay. Review is
selected by risk; in retained archival routes one whole-plan review replaces the terminal phase
review. Incomplete,
exhausted, stuck, or unresolved work stops visibly.

Admitted archival finalization runs compaction once only if `docs/design-notes/**` changed. It inventories the
active index, reads batches of at most five, preserves unique decisions/contracts/constraints/
exceptions/examples, and shows the diff. Cross-note merge/delete requires approval; headless mode
leaves the diff and exits `42`.

App Podman/Sandbox finalization differs from native/non-app ownership: coordinator compaction precedes
the sole result-only source review, then one lifecycle-only worker validates unchanged source and
commits a separate archive without a learning commit. Original live review authority/source/scope
are checked before accepting those commits; no saved report or automatic rerun repairs lost authority.
Explicitly confirmed bounded delivery may record outstanding live checks as deferred instead of
passed; preserve their protocols and do not reinterpret archival as full rollout acceptance.

Root-canonical workflow scripts bundle into native plugins. Run script sync and marketplace
generation as owned by [plugin-registry.design.md](plugin-registry.design.md); no local mirror.
