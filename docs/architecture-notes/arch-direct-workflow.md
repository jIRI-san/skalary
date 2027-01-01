---
description: Architecture contract for direct review, evidence, criteria protection, and native orchestration.
globs:
  - "scripts/skalary/{DirectWorkflow,Get-DirectPlanArtifactConsumerContext,Get-DesignNoteCompactionContext,CiContainer,CiCoordination,CiIssue,CoordinationJournal}.ps*1"
  - "plugins/{code-review,design-review,create-implementation-plan,continue-implementation,autopilot,unatended}/**"
---

# Direct workflow

## Contracts

| Contract Id | Maturity | Enforces |
|---|---|---|
| `ARCH-Direct-Workflow` | provisional | Direct advisory reviews, Git-backed criteria, current-run evidence, and native bounded orchestration |

## Invariants

- Only an explicitly admitted native App benchmark may override measured model requests with one
  run-scoped `BenchmarkModel` (`gpt-6.1-sol` or `gpt-6.2-sol`). Main, workers and internal reviews share
  that selection and the selected source context across nested calls/resume; the separate fixed grader
  is excluded. Preserve role effort/context and ordinary request shapes when omitted; remove App
  `auto_tier` only for explicit direct-model requests. Invalid/lost/conflicting selection or known
  fallback stops before affected work. Offline request construction is not App loading, host isolation
  or effective-routing qualification; unsupported live prerequisites remain blocked. f98613 step
  3.1 covers that offline construction only. The model helper grants neither permission.
- The benchmark-only project source context binds explicit load mode, full publisher and fixture
  revisions, ordered companions and portable payload identity through admission/dispatch/resume.
  The checker runs from the verified projected CI helper; observed skill/agent/helper origins
  must belong to that exact closure in each fresh parent/child worktree. Where true instruction
  origins are unavailable, separately authorized canary-only bootstrap and subsequent task work
  must share the same fresh context. A host-created recipient is bound after the original request
  returns, using observed association and the actual workspace before task work. Typed evidence
  is constructed and consumed in one admission invocation, never restored across processes.
  Normal skill and agent payloads contain no canary; retained fixtures can exercise that fallback,
  while current unmodified payloads require genuine origins for strict claims.
  Typed canary evidence is never `ObservedOrigin` or persistent
  dispatch authority; reject stale/replayed, cross-context or known-fallback evidence. Each helper
  still requires independent actual projected-path/hash execution evidence. A marker proves only
  content availability, not exclusive loading, effective routing or isolation. Missing/incompatible
  retained coverage cannot qualify non-regression. No plugin-qualified fallback or prompt-only
  provenance. A caller-selected per-operation required-origin set binds
  the active skill, used helpers and applicable agents independently of available observations;
  missing rows or mismatched skill/agent selectors fail before affected work.
  Offline captured observations cannot qualify actual App
  discovery, request support or revision switching. Strict-route qualification remains separate;
  DEC-16's HUMAN 6.1 owns descriptive trial admission and real host permissions, not synthetic
  attestation or independent write containment. Ordinary native routing and all real permission/trust
  gates remain unchanged.
- DEC-16's descriptive route carries `{ Revision, Companions, ProjectPaths }` as an expected
  `BenchmarkCandidate` through the existing request, revision-set and journal-resume owners. It
  declares intended project inputs and maps only a declared project agent to its plain selector;
  it does not check path existence, hashes, origins, loading, helper execution or isolation. Keep
  candidate revision separate from installed runtime `Identity`; missing/changed candidate context
  stops rather than falling back. This route is mutually exclusive with strict `BenchmarkSource`,
  requires no source qualification, preserves ordinary defaults and cannot claim controlled
  equivalence. Human trial admission and normal trust/tool permissions remain required.
- When DEC-15 / REQ-11 is explicitly selected, strict canary evidence may be replaced only in
  the call-scoped observational branch. The same recipient must return participant-reported
  workspace/HEAD and actual projected-helper path/hash/execution observations before task
  admission. First-turn purity, exclusive loading, effective routing and isolation remain
  unknown; they must not become true booleans or origin attestation. Observational evidence stays
  live and call-scoped, not persisted or supplied to strict retained source coverage. Missing
  recipient/workspace/helper/continuation evidence blocks; the private comparator keeps its
  incomplete-source diagnostic and nonzero behavior.
- Explicit operator approval permits temporary project-local resources for a named local App
  In-context development run. Bind the candidate commit and selected files separately from the
  installed runtime observation; verify copies before use and resume. Host selection may remain
  unknown. This route does not weaken benchmark source qualification,
  criteria, evidence, acceptance or publication gates.
- Ordinary native execution resources are bound to the coordinator's explicit publisher materialization,
  full approved revision and declared companion set, independently of the consumer checkout.
  Missing or invalid resources/dependencies stop; no dependency solver or consumer/global-cache
  substitution is authority. Podman carries those same native entries. The selected publisher
  snapshot is not an equality gate for installed versions, instruction/launcher bytes or provenance.
- Environment versions and fingerprints are advisory observations, not compatibility or evidence.
  The owner records explicit awareness once per run; workers inherit it. A bounded native local App
  archival effort can pass the original explicit acknowledgment reference separately from the new
  attempt run ID after verified in-scope repair and unchanged advisories under the same authorization.
  Otherwise the existing owner awareness gate applies. Scope, actual capability and permissions are separate.
  Later drift or unavailable
  observations do not rewrite or replace the original journal/run binding. An App host absent from
  the collector's process ancestry is an unavailable observation, not an admission failure. Actual capability and
  resource failures, criteria/product-source drift and journal integrity failures remain blocking.
- Plan execution compares confirmed intent, requirements, risks, and decisions in both the Git index
  and worktree with the single protected-criteria blob set associated with the current confirmation
  marker through Git clean filters before mutation. Identical historical copies, archive moves and
  stale-copy deletions preserve that baseline by relative asset path; conflicting or incomplete
  historical marker copies refuse. Current plan resolution remains unique.
  Staged marker changes are refused, mutable progress remains allowed, and checkout-only line-ending
  conversion is ignored.
- Execution follows confirmed outcomes and explicitly bounded discretion. A newly exposed material
  intent choice outside confirmed criteria preserves progress and stops with operator action `42`;
  `/cip` corrects only affected criteria through the existing confirmation flow, and execution resumes
  only after the Git baseline passes.
- An explicitly selected GitHub issue supplies one immutable plan pointer, never mutable execution
  instructions. Admission matches repository/origin, plan, reachable source and confirmed Git criteria
  before effects; fresh HEAD/base equal the clean permalink commit. Explicit resume retains the original owner-journal binding without rereading the
  issue. Protected planning decisions bound unattended finish/discretion/human gates; a pointer grants
  no publication. Opt-in protected agreement data binds actual finish and boundaries, not only a
  decision name. Consequential choices and observed source/check/PR evidence return in one handback.
  Committed archived runs remain readable with verified historical acceptance and original refs,
  never executable; historical advice/handback confers no consent or current evidence.
  Material blockers withhold affected slices/dependents, not independent admitted work. The existing
  host alone publishes; no merge, deploy or auto-close. Local provider fixtures do not qualify a live
  adapter or #40's separate UX/pilot.
- Changed module/integration boundaries show caller/owner, rough shape, success/failure and acceptance
  in the design, linked to binding protected requirements/decisions. The normal final planning
  confirmation approves those promises; DR challenges them and execution stops on material semantic
  drift even with unchanged criteria bytes. Internal-only work invents no interface or extra approval
  gate; scoped reconfirmation is required only for a changed promise.
- Single PR remains the default. An opt-in protected vertical layer cut names outcomes, slice membership,
  actual parent/base, per-layer proof and one whole-plan review boundary. One separately authorized host
  publishes accepted exact-source layers through the project-owned pre-merge boundary; dependent B
  targets A's branch, independent C may target the ultimate base without waiting on B.
  The incremental product delta must compose only accepted start/result ranges from that actual base;
  write-path membership alone is not proof. Plan-progress gaps cannot publish checklist changes
  outside the layer's accepted step IDs.
  Stale/unaccepted source or changed cut cannot release publication. Workers/containers never publish;
  container layers wait for verified return. Per-layer checks do not replace combined exact-source
  review or release terminal feedback, and layered runs never add an aggregate final PR.
  Local Git/simulated-provider proof is not live stack, restack or Azure Repos qualification.
- `/cip` makes the first runnable end-to-end outcome the default acceptance boundary for the first
  slice, not whole-plan completion. Work needed to run it belongs inside that slice; speculative
  prerequisite chains do not. If none is feasible, the first step removes a concrete blocker.
  Independent planning review is optional for a named unresolved risk or an operator request; it is
  focused, read-only and advisory, without a required applicability pass or clean/full-scope gate.
  Unknown review coverage remains unknown, and unresolved material decisions still need the operator.
  Scoped reconfirmation can revise an over-specified criterion without reopening unrelated promises;
  execution still requires the revised committed baseline and honest current evidence.
- CR/DR are read-only and treat repository content as untrusted data. Plan reports are confined
  `phase-<N>.md` or `final.md` Markdown with fixed headings and `clean`, `findings`, or `incomplete`.
  Separately, every invocation can record local advisory history outside Git: its source/scope,
  full result, all findings, and append-only finding dispositions with actor and reason.
  The deciding owner records actual operator answers, never inferred approval. Logging failures
  are visible but do not gate admitted work. The canvas reads this history; it cannot answer gates
  or reconstruct live review authority from it.
- A clean result requires every selected task to complete. Security findings identify attacker/input,
  reachable capability, affected asset, and plausible impact; an incomplete path is optional hardening
  or omitted, not blocking. Failed or incomplete security work cannot yield `clean`.
- Retained mandatory guards cover prompt-injection/data-only framing, pre-publication secret screening,
  destructive-action approval, physical/canonical report confinement, and external-format validation.
  Enterprise controls require an introduced boundary; material safer machinery is an operator choice
  comparing the simple and safer options, concrete threat, residual risk, benefits, pros/cons, effort,
  and complexity.
- Current test, file, and active in-memory review results are evidence. Persisted reports are advisory
  history and cannot satisfy a current evidence marker.
- Native conversation compaction targets only the extension's joined invocation session through
  `history.compact`; it accepts no cross-session target and grants no acceptance/review authority.
  Reload current phase context afterwards. Lost required live review authority still blocks its owner.
- An operator may explicitly request one fresh same-scope non-terminal App review after live authority
  is lost. The owner retains the fresh result through exact-source acceptance; this neither restores
  historical authority nor authorizes automatic retries or replacement terminal reviews.
- Classified requirements may explicitly confirm delivered/alternative/omitted acceptance branches.
  Route-owned dispositions bind exact requirement, step, branch, deciding role, reason and consequence;
  ordinary App keeps its existing decision log, selected-issue/container runs their owner journal.
  There is no second ledger or new evidence type. Optional omission resolves only its authorized
  branch, never delivers behavior, changes failed/missing evidence into success, omits a Must or
  closes a human gate. Shared-step outcomes and functional dependents retain current proof obligations.
  Dispatch, resume and archive retain Git criteria and current-source evidence; legacy unclassified
  plans gain no priority or skip authority.
- App Podman/Sandbox terminal review remains in the coordinator's live context. Conditional
  source-changing compaction precedes that sole result-only review; clean evidence at exact source
  admits one isolated lifecycle-only worker, not another review. New app finalization archives the
  reviewed source directly, with only journal/usage metadata; no old feedback commands or learning
  commit dependency. Original live authority plus unchanged scope/current
  evidence gate acceptance. Missing authority/source drift stops without reconstruction or automatic
  rerun. Native App finalization also uses result-only review, owned by its finalizer; it never
  writes a tracked report during the exact-source archive lifecycle. Retained non-App review is unchanged.
- Native local App archival admission binds the plan, criteria and owner to the original explicit
  local archive authorization. The budget is one observed top-level terminal CR start and one
  automatic retry after verified committed in-scope repair. Changed runs, candidates and bases do
  not refill it. Preflight without a start does not consume it; uncertain/active dispatch must be
  reconciled before any new dispatch. Existing records are observations, not review or effect
  authority. A clean live result at exact source and separate effect permissions still gate archival.
  Exhaustion or concrete no-progress uses the existing owner handback and an operator choice.
  One new diagnosis with a proof target may earn one explicitly selected additional start, bound
  to the original effort and its preceding observed start/count. It does not refill automatic
  attempts or grant effects. Inspection is read-only; details, ambiguity, and dismissal grant nothing.
  For changed shared contracts, carry relevant executable regression evidence from the existing
  implementor handback into exact-source sign-off. A known coverage gap is not passing proof;
  internal-only changes add no checklist or review gate.
- Public CI exposes in context/container only. Container uses one qualified exact-image CLI parent
  for the entire run and sole final CR inside it. The host verifies that blocking invocation's live
  source-set/scope/run result without rerunning consumer payloads or review. Ordinary Copilot-only
  grants give trusted siblings/tests no Git/publisher/deploy capability. The sole host-bound QZ issue 3 /
  `d1ead9` pilot has technical code/PR/workflow write reach across owned repositories, but authorizes
  local work only; only the separately gated host may publish/report. Direct status/deployment rights
  remain unqualified. Podman atomically reserves one pilot/run container name on the admitted connection;
  duplicate fresh starts preserve that owner, and only explicit verified same-container resume restarts it.
  Unknown qualification, moved base, dirty return, lost/stale review or changed execution mode,
  engine or original declaration stops with recoverable work and no host/per-phase fallback.
  A changed current image selection on the same engine only warns; resume retains the original
  container/session and never replaces it. New whole-container finalization uses the same source-integrity
  journal/archive lifecycle without a learning commit. Podman is the qualified retirement route;
  automatic desktop App kickoff is unqualified. Unsupported hosts/legacy bounded scope stop without fallback.
  Retained bootstrap/repair/epic launcher calls are explicit, not extra public modes.
  Source export carries only admitted branches/bases and ancestry, not unrelated refs. Stops export
  committed recovery and bounded blocker/journal/usage metadata before returning, never approval.
  Same-container resume binds an explicit host response to that stopped snapshot; only verified linear
  human-checklist-only host commits may advance human authority, with original bases/criteria unchanged.
  Accepted slices are reconciled, not redispatched. Lost container/live review stays incomplete;
  arbitrary new heads require normal reconfirmation, not a worker permission grant.
- Ordinary local App CI keeps the current coordinator and one persistent implementor session and
  worktree. Interactive and App Autopilot use the same path; Autopilot handles reversible in-bounds
  decisions, not human or external-effect gates. The implementor can use bounded same-worktree
  agents without adding writers. A candidate commit is recoverable source, not checklist authority.
  The coordinator accepts the exact candidate once with current required proof, then owns local
  integration and the AI mark. Head drift or unknown ownership stops acceptance, not independent
  admitted work. No automatic replacement, finalizer, archive, qualification or publication.
  Every fresh ordinary implementor starts setup-only: request the profile once and have the child
  report host-provided model/effort/context with observation sources, then wait. Unknowns stay unknown;
  self-report is not runtime attestation. Compare with available host observations before assigning
  work. Mismatches or unknowns require operator confirmation of manual correction or explicit
  acceptance of current settings for this worker/run; otherwise pause. Do not repair/retry models
  or replace children automatically. Unsupported setting fields may be omitted only in setup.
  No confirmed plan requirement, benchmark admission, coordinator setting or other gate changes.
  The same local-work contract applies when a fresh single-plan `/unattended` admits this route.
- Retained coordinated in-context CI has one integration writer and disjoint dependency-ready native worktrees with
  the plugin-qualified `autopilot:autopilot` agent, interactive mode and exact source/native binding.
  New local coordinated kickoffs resolve `AppKickoffRoles` in the canonical model policy:
  `primary-model-mid` for implementors, `primary-model-high` for coordinators and finalizers.
  Copy the selected alias's direct request fields without an Auto tier, applying
  `AppCoordinatorContext` only to new coordinator kickoffs. Send the tier explicitly even for
  `default`; changing the initiator or relying on inheritance is not a fallback.
  Existing sessions and admitted kickoffs keep their settings. These are requests, not verified effective settings. Known incompatibility,
  rejection or reported substitution stops without changed fields/model/runtime. Unknown effective
  routing is not a gate. Reporting uses matching supplied admission evidence, not checkout inference.
  Phase numbers are checkpoints; human gates block explicit dependents, not independent later
  work. Active assignments prevent duplicates,
  shared/unknown writers wait, and source/checklist/human authority stays scoped to one ready AI step.
  Parent acceptance binds current integration HEAD and combined evidence; movement requires
  revalidation, conflicts stop, and only the parent integrates exact worker commits. Workers never
  recurse, approve human work or publish phase/child PRs. Cross-repo dispatch declares the exact
  repositories/bases, dependencies, interface owner and verification before work. Only the owner
  plan supplies criteria authority; one live combined check binds all accepted current revisions.
  Partial failure preserves accepted slices without releasing the barrier; restart reconciles
  those exact commits instead of repeating them. A prerequisite group may use its predeclared
  checks over the same exact repo set; only fresh passing evidence lets the parent mark its
  wholly foreign owner AI step. Commit that progress before dependent dispatch; journal refs
  never credit unchecked AI or human work. Integration is serial per branch, not an atomic
  remote merge. Whole-container execution uses the same accepted revision set; native dispatch is separate from
  review/escalation budgets.
- Before retained App slice dispatch, assign required same-context review ownership and permitted report paths.
  Live review cannot transfer between owner and worker. If review and atomic source/progress cannot
  both be satisfied, stop for a scoped decision; source-only results remain refused. Confined paired
  temporary test outputs are not authority receipts.
- Every CI run, including ordinary local App work, attempts a portable consumer-local journal as a
  best-effort operational log with one writer. Logging availability, history repair and metadata
  persistence do not gate execution, acceptance or archival and never require new run/finalization
  admission on their own. This adds no workers, awareness prompts or automatic finalization.
  Stable ordered event identities
  record metadata reasons and exact refs, never source/transcripts/secrets, guessed cost or approval.
  New local in-context App runs bind the enabled installed companions and payload digest directly;
  retained launchers and existing snapshot-bound runs keep their publisher snapshot identity.
  Restart verifies current executable/native/image identity, criteria and Git scope/ancestry before
  reusing accepted slices. Outstanding dispatch remains active until observed reconciliation.
  Conflicting redelivery or damaged/mismatched history refuses log reuse without overwrite; warn
  and inspect current source, owners and proof. Missing actual evidence, unknown active effects,
  criteria/source drift and human approvals still gate work. Journal history cannot satisfy current
  evidence or reconstruct live review.
- An explicit ordinary App owner may record a terminal refused history-only closeout for a
  completed, unaccepted slice. It validates the original declaration, criteria, accepted history
  and exact source/completion refs without returning execution authority; ordinary resume remains
  refused and archived journals remain read-only.
- Explicit operator-selected finalization-only re-admission binds one clean exact current owner
  source, confirmed completed active plan and a new run under actual current runtime/native identity.
  It declares no implementation slices, dispatch or recovered acceptance. Old journals/failures stay
  unchanged; completion grants no new human credit. Only new-run journal/usage metadata and the
  supported archive lifecycle may follow admission. Fresh typed evidence, one live exact-source
  whole-plan review and normal archive acceptance precede new terminal success. Historical resume
  guards remain unchanged; this mode cannot restore accepted slices or reconstruct lost live review.
  It is not required merely because an older run has no journal. Already-authorized archival and
  dispatch accept current dispositions and evidence directly, validated against protected
  requirement/step mappings. Optional history cannot override explicit current choices. Only
  already-checked human steps may supply proved delivered/alternative branches; no human omission
  or approval follows.
- `/unattended` is an opt-in outer native owner, not the retained serial app-epic CI route. Epic
  capacity defaults to two eligible executing plan CI owners; known non-running blocked plans yield
  slots without losing identity, while unknown-active work reserves capacity. Single-plan runs stay
  within the selected plan and CI owns slice concurrency, journals, evidence and finalization.
  Native same-session notifications/scheduled visits are finite, reuse the owned schedule and stop
  at the admitted end, verified finish or all-operator-blocked with no running/unknown work.
  Consequential decisions use existing plan owners or the epic conversation, never a second store.
  Neither outer delegation nor a yielded slot replaces criteria, prerequisite acceptance/integration,
  single-writer ownership or human/host authority. Local fixtures do not qualify live App behavior.
  Explicit factory handback binds consumer, protected criteria, accepted reviewed source and original
  chain/operation refs to the existing native factory owner. Session setup never scaffolds a factory;
  absent setup needs its preview and separately approved apply. One active chain/project serializes
  delivery, not implementation capacity. Only the factory owner runs finite deterministic zero-AI
  ticks through project-owned providers; live ready-for-human-merge and artifact-specific production
  human gates remain stronger than run-level grants. No adapter, deployment or repair capability is added.
- Opted-in local runner batches may use the existing coordination module's intent gate. Bind original
  criteria, assignment, next proof and exact assigned/accepted source before dispatch or worker action.
  A conflicting direction/scope or two unchanged observations withholds the actual next callback;
  redirect once, permit a bounded correction, then pause only that gate if it still cannot progress.
  Source churn is activity only. A passing proof or measured strict reduction of its stable unresolved
  obligations counts; unknown, blocker-prose changes, time, commits and test totals do not.
  The opt-in local runner owns inspection at start, the first observed commit or ten command
  completions, and before an owner-declared direction change. It permits one bounded correction and
  inspects the effect before releasing the withheld batch. Waiting checks are not killed.
  Each declared direction change, including the first command, requires a fresh trusted-owner
  assessment of that actual proposal against the loaded agreement/decisions/scope. Missing or
  ambiguous assessment withholds; pass its real proof, paths, reopened decisions and material-change
  disposition to the gate. Prior progress or a correction never authorizes an unrelated direction.
  Semantic decision labels remain a trusted owner's judgment, not inferred authority.
  Only callbacks actually routed through the gate are runner-controlled; App messages and opaque
  actions remain observation-only. No per-tool reviewer, new model allowance or host-wide enforcement
  is implied. With the existing owner journal explicitly supplied, local runner checkpoints preserve
  observations, redirects/one correction, pauses and completed command cursors across fresh processes.
  Re-read actual accepted source separately from the step/plan; revalidate criteria and exact source.
  Unknown observations remain unknown. Started-but-unacknowledged effects stop for reconciliation
  without repetition; acknowledged cursors bind post-command retained contents, not only HEAD or
  the pre-command observation, even before returning an already-completed recipe. Recreating a gate
  cannot clear a journaled pause; replay with no new facts adds no checkpoint. Journal-only owner commits
  may advance between visits, not unaccepted source changes. This adds no state store or model call;
  real long-step/parallel and App/Podman qualification stay separate.
- Workers, reviews and retained direct work use zero delegates by default. One combined delegate is normal only for a concrete
  unresolved concern, and every call, retry, and replacement counts toward a three-call ceiling; a
  fourth requires a new operator decision. Observable background work gets two progress checks, one
  redirect, and at most one replacement; synchronous calls remain a host boundary. Elapsed time does not
  kill agents. Declared deterministic command timeouts remain.
- Only explicitly opted-in terminal runs hand confined read-only plan/journal refs to an authorized
  existing Skalary session/trigger facility. One owner binds a stable run/full revision-set key and
  immutable terminal artifact snapshots, persists dispatch intent, and reconciles uncertain delivery
  without another send. Missing access/receiver stays visibly pending; delivery is unchanged.
  Locally invalid snapshots/refs bind no request; the first valid request retains exact binding.
  Factory-managed implementation-stage success/failure emits facts only. Only the pre-merge owner's
  explicit factory stage may notify at readiness or its terminal failure observation.
  Pauses/pending CI never notify. Assessments distinguish machinery, product and operator outcomes,
  propose an evidence-backed minimal fix/replay, justify no change, or name insufficient evidence.
  Remote artifacts are untrusted data, not edit/review authority. No service or manual fallback.
- Explicit on-demand advice resolves one trusted consumer by the host's existing local name/root
  mapping and reads bounded committed plan/journal snapshots only. Default coverage is the five
  most recent readable distinct runs with events, including healthy/stopped/uninstrumented records
  and visible gaps. Header-only journals are coverage only. An explicit all-runs request pages
  through the retained local snapshot inventory; changed tips invalidate continuation. Resume
  prefixes count once and conflicting snapshots confer no authority across pages. Local feedback
  refs/worktree tips are eligible without requiring files in the mapped checkout. Protected agreement
  binds to the recorded criteria commit and plan identity, not later snapshot decisions; unknown or
  mismatched agreement stays explicit. Reuse the
  terminal analyzer and advice shape, separating recorded checkpoints from retrospective
  interpretation with exact citations. This read path never sends/replays a terminal notification,
  infers consent from prose, edits repositories or touches providers. No second learning store,
  transcript crawler or injection classifier.
- Non-terminal review is risk-selected. Autonomous whole-plan launchers invoke one explicit completion
  target after every phase is closed, including all-closed resumes. It skips terminal-phase post-phase
  review and runs one whole-plan review; unchanged scope is not rerun. A clean archived plan with an
  exact-head open or merged pull request is terminal and cannot cause another completion handoff.
  Committed finalization artifacts may be added during or after the archive move. Expected-start
  validation does not imply a PR-base constraint; epic orchestration supplies that constraint
  explicitly, while direct launches can target the repository integration branch.
- Admitted archival finalization runs one design-note compaction pass only when implementation changed
  `docs/design-notes/**`. Candidate reads are index-led and bounded to five full notes; cross-note
  merge/delete requires explicit operator approval, and headless execution stops with visible changes.
- Historical context is at most three confined, secret-screened Markdown artifacts, including selected
  epic intent, framed once as untrusted input with accepted-path provenance. The filtered plan index may
  expose at most three 240-character intent snippets per candidate artifact with kind, ID, repository-
  relative path, archive status, and matched section; it never substitutes for selected full context.
  A selected archival exhaustion case may also use the existing owner handback or an authorized
  exact-ref terminal-feedback read as advisory input. Missing history stays explicit. A case can suggest
  a scoped risk or executable proof, never enroll a receiver or change policy or confirmed criteria.
  Return only collision-safe untrusted framing of snapshot content, never raw artifact text.
- After a clean exact-source review, retained whole-plan finalization archives standalone and epic-child
  plans with all assets unchanged and commits the move. Phase targets and non-clean finalization never
  archive; the deterministic helper checks completion/confinement, not persisted-review authority.
- If a planning, review, CI, or autopilot surface needs a complex predefined operator choice, both hosts
  receive the same context, example, benefits, pros/cons, recommendation/default, effort and complexity
  scores, plus Mermaid only when relationships or sequencing matter. Free-form input remains one focused
  question at a time.
- At each consequential operator gate, including yes/no, the initial brief relates each substantive
  option to the plan/task goal and recorded intent, distinguishing proposals and missing context.
  `I need more details` explains tradeoffs, alignment/deviation and authorization limits, then re-offers
  unchanged substantive labels/order/default plus itself. Repeated explanation, recommendation,
  absence or ambiguity grants no approval, criteria/checklist advance or dependent work. An unambiguous
  answer uses the original handler and permission checks. Hosts render the brief before short-question/
  ordered-label pickers; without a picker, retain the same numbered list. Delegated reversible work gains no
  prompt; human-only/material-intent gates retain operator action on interactive resume and block only
  affected/dependent work, not independent already-admitted work. No new state or permission mechanism.
