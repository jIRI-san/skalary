# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation. `/cip` owns acceptance, current risk assessment and any control changes.

## Goal

Explain how well current execution controls prevent another long, expensive failed attempt, and
tighten demonstrated gaps without replacing the existing control loop.

## Desired outcome

Review the Klikety taskbar incident against current code and actual harness coverage. Distinguish
enforced controls, instruction-only guidance and unobservable execution. Demonstrate where relevant
failure patterns stop or remain uncontrolled; make targeted changes only where evidence warrants them.
Consume the confirmed priority and structural-constraint agreement from 7f4904.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Operator wording: "agent spending 19hours and 1/3 of my token budget on failed attempt to add task bar control in klikety repo (archived session)."
- Operator wording: "i think we added some prevenance against that, but i would like to review it and understand how well we are now guarded against such behavior, and if needed, tighten the control loop."
- Confirmed interpretation: incident-led review first; no assumption that another limiter is needed
  or that existing tests prove universal coverage. The desired result is an understandable assessment
  plus demonstrated fixes for actual gaps. Must prioritizes solution-seeking, not indefinite churn.
- Scope/exception: the incident duration and usage are operator-reported, not independently measured.
  No transcript was located in the last 30 days of indexed cloud/local session history during CEP.
  Obtain a selected archived session reference or label reconstruction evidence unavailable.

## Success signals

- A coverage assessment names the control, owning runtime, trigger, actual stop/recovery behavior and
  limits; it does not substitute configured policy for live enforcement.
- A reproducible stalled-work case shows the intervention boundary and retained work. A progressing
  case demonstrates that healthy long work is not mistaken for churn.
- Selected fixes are compared with the pre-change behavior on the same scenario and source scope;
  runtime claims are qualified only for the route actually observed.

## Non-goals

- Claiming all App/CLI/VS Code work is guarded because a local runner test passes.
- Arbitrary time/token caps, elapsed-time cancellation, a watchdog service, generic semantic
  classifier, new scheduler, or unlimited Must retries.
- Weakening acceptance to claim progress, discarding recoverable work, or bypassing human gates.
- Editing Klikety or replaying a costly live incident without separately selected scope/authority.

### Delegated discretion and deferred choices

- Dependency: 7f4904 - planning-agreement supplies the agreed priority/constraint interface before
  this child's implementation. Preliminary read-only evidence gathering can inform `/cip` without
  satisfying that dependency or marking implementation complete.
- Interface: existing CI/autopilot owner, `Invoke-CiIntentRunner.ps1`, `CiCoordination.psm1`, current
  evidence and existing recovery records. Assess actual App and container exposure, not only scripts.
- Observed starting point: the opt-in runner checks at start, after an observed commit or ten
  scheduled command completions, and before declared direction changes. Stable unresolved obligations,
  not source churn, measure progress. Two non-progress observations redirect; an unsuccessful bounded
  correction pauses the gate. Ordinary App calls and opaque command internals are observation-only.
  These are source/documentation findings, not new live-host qualification.
- Requirement candidates: coverage report; bounded incident evidence; replay/counterexample;
  demonstrated correction for a selected gap; alignment with priority and change constraints.
- Risks: missing incident source; bypassed opt-in route; opaque synchronous work; unavailable or delayed
  usage data; apparent progress that does not advance the outcome; false stops on healthy work;
  restart/compaction losing intervention state. `/cip` disposes each into acceptance, mitigation or
  an explicit non-goal rather than inventing retrospective evidence.
- Deferred choices, owner `/cip`: selected incident and runtime, recovery/stop thresholds, whether any
  resource ceiling is wanted and observable, and notification/resume behavior when the operator is
  absent. If the desired host cannot enforce a control, state the limitation and confirm the response;
  do not silently substitute advisory prose for enforcement.

## Definition of done

- Deliver the evidence-led coverage explanation, resolve selected gaps with repeatable before/after
  proof, retain uncertainty and recoverable work explicitly, and update the owning runtime notes.
  No numeric limit or control change is approved by this scaffold.

## Pending child planning follow-up

- Source/date: operator in this child's planning interview, 2026-12-11.
- Selected operator wording: "/cip starts investing in preparing plan which adds a lot of stuff just
  to address some vague requirement from user".
- Selected operator wording: "mainly /ci working on plan phase or step and then gaing off track,
  getting stuck on some relativelly small issue and spending a lot of time and tokens on it."
- Selected operator wording: "we should have signals which identify how well is the agent work
  adding to getting things done already".
- Proposed interpretation, not confirmed criteria: assess both planning scope inflation and execution
  rabbit holes. Progress toward a chosen subproblem is insufficient if that subproblem no longer
  materially helps the desired outcome or its solution grows out of proportion to its value.
  The emphasis is on `/ci`, with `/cip` as an earlier place to avoid unnecessary work.
- Example question answered by the operator on 2026-12-11: "status of operation available in real
  time on the ui", which the operator considers "nice to have" and where "they can live with there
  being some delay up to minutes", becomes an agent-invented hard requirement for real-time status
  extraction, propagation and supporting code.
- Evidence classification: operator-supplied illustrative example, not a recovered Klikety incident
  trace, measured runtime behavior, or executed synthetic replay. Minutes of acceptable delay apply
  to this example, not a universal freshness threshold or an approved criterion for this plan.
- Proposed interpretation: prevent an ambiguous quality word from becoming an expensive hard promise.
  In planning, clarify the meaningful tolerance before designing extra mechanisms around the stricter
  reading. In execution, compare the proposed work with the confirmed outcome/tolerance; technical
  progress on a stricter, unrequested interpretation does not justify continuing that tangent.
- Question disposition: the operator selected "Confirm this behavior — recommended" on 2026-12-11.
  DEC-1 records the selected condition, behavior and exception: material ambiguity pauses the extra
  design/tangent it introduces, not independent work; an existing confirmed tolerance and delegation
  avoid another question. This resolves that interview choice, not whole-plan confirmation.
- Selected environment, operator answer on 2026-12-11: "copilot app". Actual coverage assessment
  targets the App workflow; in-context versus container execution has not been specified.
  Selection is not evidence that the opt-in runner controls ordinary App activity.
- Remaining questions: observable signals beyond this example, actual App route coverage and bounded
  recovery integration. No numeric budget, new limiter or production implementation is approved;
  the later decisions below select checkpoint and recovery behavior for planning.
  No implementation checklist item or final confirmation advances from DEC-1.
- Current source finding, not live App qualification: the opt-in local intent gate measures a passing
  named proof or strict reduction in its stable unresolved obligations; source churn, commits and
  changed blocker prose are activity only. Its runner can inspect at its declared boundaries, allow
  one correction and then pause the affected gate. It applies only to commands routed through that
  entrypoint, not ordinary App worker sessions or opaque in-progress actions.
- App coordination finding, not live qualification: the existing App route dispatches isolated
  sessions for scoped steps, then validates returned exact-source results before owner acceptance.
  Current guidance exposes session status and worker results at coordination response points; it
  does not establish a continuous in-flight value signal or interruption policy for ordinary App
  work. Static tests and local fixtures are not proof of live App coverage.
- Candidate distinction for `/ci`: proof progress answers whether the named check is passing or its
  obligations are narrowing; outcome relevance asks whether the proposed work still serves the
  confirmed minimum outcome within allowed alternatives and constraints. The latter must consume
  7f4904's confirmed interface; do not infer it from commits, activity, token use, elapsed time or a
  worker's unverified progress claim.
- Original runtime question, owned by this child's `/cip` gate: when an App worker's observed proposal
  no longer has demonstrated outcome relevance, should the coordinator permit one bounded correction,
  pause immediately, or wait for the worker result? The selection below resolves the response;
  signal and checkpoint definitions remain pending before criteria.
- Question disposition: on 2026-12-11, the operator selected "Checkpoint, allow one correction, then
  pause — recommended." DEC-2 records checking evidence/direction at an observable proof/result
  boundary, allowing one goal-aligned correction, then pausing the affected slice if progress still
  is not demonstrated; independent work may continue. This planning choice does not itself authorize
  implementation or an interrupt during an opaque action.
- Original boundary question: current App coordination describes one isolated worker per ready plan
  step, followed by returned-result validation. It does not specify intermediate proof checkpoints
  within a worker step. Using only that existing result boundary versus adding intermediate yields
  affects how early the stop can occur and how much coordination overhead the plan introduces.
  DEC-3 below records the operator's later selection after the POC.
- Conditional selection, operator follow-up on 2026-12-11: "ok, let's go with A, but we need a POC
  which will prove that we can do this before we commit to this. can you run such small poc as a part
  of planning process?" This initially made intermediate checkpoints conditional on POC review;
  the later disposition below resolves that condition.
- POC boundary: use one isolated App child session and disposable worktree scratch artifacts. The
  worker reports a first actual artifact/proof and yields; the coordinator inspects it and withholds
  continuation; only after an explicit coordinator message may the worker produce the second
  artifact. No product files, `/ci`, incident replay, opaque-action interruption, or integration into
  this branch. A successful turn-boundary demo proves only that bounded session protocol, not live
  `/ci` value measurement, automatic monitoring, or universal App enforcement. If exact yield,
  coordinator observation, or source preservation cannot be demonstrated, record the POC
  inconclusive and keep DEC-2 conditional.
- POC outcome, 2026-12-11: verified the worker idle with checkpoint 1 present and checkpoint 2
  absent; sent explicit continuation only after inspecting the artifact; then verified checkpoint 2,
  unchanged checkpoint 1, unchanged HEAD and no product changes. `assets/design.md` retains the
  evidence and limits. Cooperative session-turn checkpoint feasibility passed. No final confirmation
  advanced from the POC itself.
- Post-POC disposition, operator on 2026-12-11: "ok, then that answers the question, we go with A."
  DEC-3 adopts cooperative intermediate App checkpoints as the planning direction. Trigger timing,
  useful-progress evidence and CI integration still need definition; the POC's limits remain.
  This resolves the checkpoint-mechanism interview choice, not dependent criteria or final confirmation.
- Checkpoint-trigger interview question, owner this child's `/cip`: should the worker
  yield at the next agreed proof or a blocker requiring a changed approach/material expansion?
  Selected interpretation: coordinator names a small next proof before a batch; worker returns its
  result or a newly exposed blocker before inventing a wider solution. Routine in-scope edits and
  testing within that batch do not require individual permission. This remains cooperative, not
  a timer or a guarantee against a worker failing to yield.
  Options in order: "Use proof-or-blocker checkpoints (Recommended)"; "Revise checkpoint timing";
  "I need more details". Default: "Use proof-or-blocker checkpoints (Recommended)".
  Disposition: operator selected "Use proof-or-blocker checkpoints (Recommended)" on 2026-12-11;
  DEC-3 now records that trigger. Useful-progress signals and final criteria remain pending;
  no checklist or whole-plan confirmation advances.
- Useful-progress interview question, owner this child's `/cip`: should progress count
  as either demonstrated outcome improvement or an evidence-backed narrowing of a relevant blocker,
  provided the next direction still serves the agreed outcome and bounds? Proposed example:
  a failed experiment may count when it rules out a specific approach and changes the justified next
  action. Edits, repeated attempts, more machinery or a rewritten explanation alone do not establish
  progress. Options in order: "Use evidence-backed progress (Recommended)"; "Revise progress signals";
  "I need more details". Default: "Use evidence-backed progress (Recommended)".
  Disposition: operator selected "Use evidence-backed progress (Recommended)" on 2026-12-11.
  DEC-4 records the definition; it does not define 7f4904's pending priority, omission or constraint
  semantics, and advances no implementation checklist or whole-plan confirmation.
- Recovery interview question, owner this child's `/cip`: after interruption, should the coordinator
  revalidate the exact session, assignment, criteria, source, acknowledged checkpoint and correction
  state before resuming the same worker, or require operator review after every interruption?
  Disposition: operator selected "Revalidate and resume the same worker — recommended" on 2026-12-11.
  DEC-5 records the fail-closed exception: if any binding state is missing, moved or ambiguous,
  preserve work and pause the affected slice for the operator; never replay an unknown action.
  Independent admitted work remains eligible. The POC did not test this recovery path.
- Runtime-scope question, owner this child's `/cip`: which Copilot App `/ci`
  mode should this plan qualify: **In context**, **Container**, or **both**? The user selected the
  App but has not named its public mode. The POC exercised an isolated local App project session,
  not the qualified whole-container route. Options in order: "In context only (Recommended)";
  "Container only"; "Both App modes"; "I need more details". Default: "In context only (Recommended)".
  This scope choice does not make one mode evidence for the other or claim live qualification.
  Disposition: operator selected "Both App modes" on 2026-12-11. DEC-6 records the separate route
  scope; no live container qualification or implementation follows from the selection.
- Route-equivalence follow-up, owner this child's `/cip`: if the Container route cannot support
  proof-or-blocker yielding through its existing retained parent/delegates, must it block claiming
  checkpoint coverage in both modes, or may the plan accept and explicitly report weaker Container
  coverage while applying intermediate checkpoints In context? Options: "Require both modes to meet
  DEC-2/DEC-3 (Recommended)"; "Allow route-specific weaker Container coverage"; "I need more details".
  Disposition: operator selected "Allow route-specific weaker Container coverage" on 2026-12-11.
  DEC-7 records mode-specific support and explicit residual-risk reporting. No live container
  qualification or fallback is authorized.
- Route evidence refinement: the existing Container owner may opt commands into
  `Invoke-CiIntentRunner.ps1 -Journal`, which retains proof/intervention state through its existing
  journal. This does not control native delegate actions that do not use that entrypoint; local
  fixtures do not qualify live Podman interception. Assess that route-specific boundary without
  representing the optional runner as universal Container enforcement.
- App evidence question, owner this child's `/cip`: what evidence is required before claiming
  In-context checkpoints work? Options in order: "Require one bounded App trial (Recommended)";
  "Keep verification local"; "I need more details". Default: "Require one bounded App trial (Recommended)".
  Disposition: operator selected "Require one bounded App trial (Recommended)" on 2026-12-11.
  DEC-8 requires one scratch-only trial of the actual In-context worker kickoff during implementation.
  This selection does not authorize running it during planning or confirm the whole plan.
- Scoped follow-up, 2026-12-14: the operator selected "Adapt the plan for local dogfooding
  (Recommended)" and "Confirm scoped change". DEC-8 now permits one new candidate-matched local
  dogfood App trial as described in the decision, rather than claiming native-plugin kickoff proof.
  The earlier manually directed attempt remains partial evidence only.
- Dependency boundary: 7f4904 still owns the priority/constraint interface. This follow-up does not
  define priority semantics, permit dropping requirements, or authorize edits to that sibling.
  Requirements remain template candidates and planning confirmation remains pending.
- Coordination context, 2026-12-11: the 7f4904 owner identifies priority, minimum outcome, acceptable
  alternatives and selected change bounds as its proposed interface; it remains unconfirmed.
  This child owns runtime value/progress signals. DEC-1's `/cip` portion is an interface expectation
  for that owner, not a second planning-policy implementation. Obtain its confirmed agreement and
  source revision before drafting dependent acceptance criteria.
- Dependency-owner update, 2026-12-11: the 7f4904 session reports an interview selection permitting
  orchestrator-authorized Should omission and a DEC-2 superseding blanket operator approval for
  every Should skip. Its proposed routing is Must to operator, Should to the existing orchestrator
  for value/effort/constraint assessment with reason and notification or escalation, and Could to
  implementor discretion. This is agent-reported planning context, not a verified confirmed contract.
  Do not bake the older blanket Should-escalation rule into this child's pending criteria.
  DEC-1 is unchanged: unresolved ambiguity and an already-authorized tradeoff are distinct.
- Later dependency-owner update, 2026-12-11: the 7f4904 session reports operator selection of
  priority-aware limit handling: a Must blocked by a limit goes to the operator; for Should the
  orchestrator may choose an acceptable alternative, omit with reason or ask; for Could the
  implementor may choose an alternative or omit with reason. Changing an explicit limit still
  requires its owning authorization; optional omission does not. That child owns disposition
  representation and minimal existing-consumer integration distinguishing authorized omissions
  from implemented/passing results. Its whole-plan confirmation is still pending. This remains
  agent-reported interview context, not an executable dependency contract; dependent criteria stay
  pending until the confirmed agreement and source revision are available.
- Confirmed dependency handoff, 2026-12-11: `7f4904 - planning-agreement` at
  `f3acb8b0a193d18f91fd3e5855a6cc96406b8cc1`; its committed plan carries criteria marker
  `sha256:dd99a7b22997368a82027f9b08702a7db8b6eeb3bccca42fa3a58b8f308bd3fa`.
  This resolves the planning-interface dependency above, not the implementation prerequisite.
  Consume the confirmed outcome, alternatives, bounds and dispositions through its existing owner.
  A Must conflict goes to the operator; Should decisions belong to the orchestrator and Could
  decisions to the implementor within the confirmed agreement. Explicit limits retain separate
  owning authorization. An authorized omission can be reported at completion but is neither
  delivered proof nor fulfillment of a dependency on the omitted behavior. Unclassified plans
  retain their existing semantics. Do not duplicate those rules or implement them in this child.
