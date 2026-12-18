# Decisions

**DEC-18 - Confirmed closeout proof-mapping correction (2026-12-18).**
The operator selected `Confirm mapping correction and continue (Recommended)` after
reviewing REQ-2/3/4/7/8, their unchanged Must priorities, outcomes, proof and live-work limits.
DEC-17 mapped REQ-2 to 7.1/7.2 and REQ-4/7/8 to 7.2, but 28 old step-header
references survived. Completion includes either mapping; branch validation requires both.
Those stale associations cannot resolve and must not be passed by fabricated dispositions.
Remove only these superseded associations. Historical 1.2 retains a requirement by using
REQ-3's existing frozen-task/grader record; add 1.2 to REQ-3's mapping table.
Preserve all task/outcome/grade/usage/source promises, Must priorities, historical results,
checkmarks, steps and dependencies. Current catalog proof remains at 7.1/7.2; no catalog
attempt is claimed. The operator's separate unused-v1-slot selection remains recorded.
No helper, runner, installed resource, trial allowance, paid authority or live-work hold changes.
Resume evidence-only closeout only after the scoped confirmation baseline is committed and
verified; required current review/evidence gates remain unchanged.

**DEC-17 - Bounded catalog workload with full CIP/CI (confirmed 2026-12-15).**
The operator selected `Keep full CIP/CI lifecycle`, then
`Confirm bounded catalog task (Recommended)` and finally `Confirm all five as Must`,
assigning Must to REQ-2/4/7/8/13. Replace future trial task input
with the finite flat in-memory catalog contract in REQ-2 and the current RFC. Public tests
replace withheld acceptance for this workload; preserve v1 fixtures, results, start accounting
and the unresolved/stopped correction without relabelling or automatic retry.

The existing benchmark owner automates fixture setup, test execution, grading/evidence collection
and reporting. Full CIP/CI keeps actual planning confirmations, trust, permissions and material
operator choices; no synthetic operator, pre-confirmed participant plan or removal of safety
controls. Do not promise zero interruptions or attribute the reported `cyber_policy` rejection
to an unproven cause. Refusal stops the affected attempt without retry, evasion or substitution.

Implement only offline steps 7.1/7.2: local work, no paid calls, new campaign, trial start,
installation, global settings, publication, merge, deployment or issue closure. A future catalog
campaign needs its existing live owner/operator's explicit allowance, source/model admission
and fresh baseline; the old two starts remain recorded and are not a new-task baseline.
Hold remaining Phase 6 live/correction work; this revision does not redispatch it.

Planner-added exact API/bounds, nine public outcomes and fixed two-task report selection were
selected with the affected requirements in the one final confirmation. No arbitrary fixture
loader, new runner, security-policy exception or stronger containment claim is authorized.
The relevant project limits are sourced in the RFC. Unchanged requirements/decisions retain
their existing priorities and meaning. Final confirmation admits the scoped planning baseline,
not a live start or an approval on a future participant's behalf.

**Binding catalog contract for REQ-2:** preserve
`listProducts(products)` returning a fresh array in original order. Add
`selectProducts(products, { category = null, inStockOnly = false } = {})` returning
`{ products, totalCents, countsByCategory }`. Accept 0-100 plain flat records with exactly
`id`, `category`, `priceCents`, `inStock`; unique case-sensitive IDs match
`[A-Za-z0-9-]{1,32}`, categories match `[a-z][a-z0-9-]{0,31}`, prices are integers
0-1,000,000 inclusive and stock flags are boolean. No custom prototypes/accessors/proxies,
nested values or cycles are task input. Options contain only a null/valid-string category
and boolean stock filter. Invalid ordinary input/options and duplicate IDs throw explicitly;
exact error type/message is not fixed. Apply both filters with exact category matching,
sort selected records by price ascending then ordinal ID ascending, sum/count selected
records only and leave inputs/options unchanged. Empty/no-match succeeds with `[]`, `0`,
`{}`. Shallow results suffice; count-key enumeration order is not a promise.

The public outcome IDs are `list-regression`, `category-filter`, `stock-filter`,
`combined-filters`, `price-id-order`, `selected-totals`, `empty-selection`,
`invalid-input`, `input-preservation`. All six grading dimensions retain 0-2 anchors;
catalog rubric revision 2 replaces scripted-decision language with evidence-led correction
and discloses public coverage. The offline report accepts only the fixed `tracker-v1`
(default) and `catalog-v2` selectors; foreign outcome IDs and cross-task/rubric baselines
are incompatible. These are explicit planner-added promises, not inferred operator wording.

**Confirmed proof-mapping correction (2026-12-15):** the operator selected
`Confirm proof-mapping correction (Recommended)`. Step 7.1 maps to REQ-2's runnable fixture
and narrow CatalogFixture/CatalogBoundary proof. REQ-7/13 map only to 7.2, alongside REQ-4/8,
so report/review proof cannot become a prerequisite for implementing the report. All promised
outcomes, tests, priorities and human/safety boundaries remain unchanged; no omission is admitted.

**DEC-16 - Descriptive two-session reset (confirmed 2026-12-14).** The operator selected
"Confirm reset and run (Recommended)" after choosing both review corrections. For the two
requested App attempts, stage the same candidate project skills in disposable synthetic
fixtures and carry the selected Sol 6.1 or Sol 6.2 request through measured roles; the fixed
separate grader stays excluded. The descriptive project route requires no benchmark payload
hash, origin, helper-hash or canary qualification. Record actual available observations and
unknowns, never claim controlled non-regression or prove loading from a staged file. Keep the
existing strict route optional and ordinary callers unchanged. Reuse the current App owner and
source-free model request; no additional runner, installation or settings change.

Retain sanitized per-attempt evidence directly, including partial/failure results; strict
comparator output is supplementary and its semantics remain unchanged. Preserve real host
permissions, synthetic inputs, evaluator withholding, declared write roots, active monitoring
and known-violation stops. Count all starts without reset; no automatic replacement or third
adaptation. For the selected best-effort budget policy, observe the existing account-wide
237,226.492-credit threshold from 2026-12-01 UTC when available; stop at it, and if unavailable
mark unknown without a budget-only block or workaround. Delayed/unattributed charges may exceed
it. Do not infer trial spend or remaining headroom. The operator authorizes these two trials;
normal trust/permission decisions remain human-owned. No installation, settings change,
publication, deployment or third trial is authorized. This supersedes inconsistent benchmark
admission and budget wording in earlier decisions, which remains historical.

The epic cut was confirmed on 2026-12-10; child choices below were selected in this child's interview
on 2026-12-11. Exact operator wording and interpretation are retained in intent.md. The initial plan
choices and earlier scoped replacements were confirmed previously. The operator selected
"Confirm revised plan (Recommended)" for the model-upgrade, explicit-routing and repository-retention
replacements below. Intent records that confirmation; the script-owned marker binds the agreement.
Interview selections alone were not a baseline, and this confirmation grants no paid-run authority.

**Current status:** the operator confirmed host-App amendments to DEC-8/DEC-10 and new DEC-11
after planning review and selected edits. Earlier confirmations remain history; live authority
still requires the separate live human admission. DEC-12 and DEC-13 were confirmed after the
mandatory pre-confirmation review and operator-selected edits; eligible plan-step implementation
may proceed after the planning baseline commit.

- **DEC-1 - Outcome and targets.** Initial coverage is CIP and CI. Measure plan quality and working
  implementation, valid-plan adherence and handling defects, not skill formatting or popularity.
  Compare unchanged skills across model/harness upgrades; adapt only when observed regressions
  justify it. Preserve the existing frozen quality rule, not a universal model ranking.
- **DEC-2 - Explicit App models and measured roles (confirmed scoped replacement).** Native Copilot App,
  baseline `gpt-6.1-sol`, candidate `gpt-6.2-sol`. Switch the main session, delegated work and internal
  review model selections together. Keep root high reasoning/default context and each role's
  existing non-model settings identical across arms; unsupported settings stop, not silently change.
  Use the same benchmark-enabled skill/plugin revision for both. Separate benchmark grading is
  fixed and excluded from the override; its method/model/settings are selected at human admission.
  Record requested and observable effective routing separately. No Fusion Auto proxy, silent
  fallback or App/CLI/VS Code parity claim.
- **DEC-3 - Two model arms and conditional adaptation (confirmed scoped replacement).** On one unchanged
  App harness and frozen task, run the current benchmark-enabled skill revision on Sol 6.1, then
  unchanged on Sol 6.2. A third start is reserved for an authorized regression-led adaptation on
  Sol 6.2; leave it unused on a qualifying tie/improvement or without justified authority.
  Remove the skill-free arm and its instruction-disabling prerequisite. Preserve the confirmed
  offline Node JSON-import/export task, exact truth, outcome checks and rubric.
- **DEC-4 - Scenario-answer delivery (confirmed scoped replacement).** The
  earlier selection was "Script a test operator (Recommended)". The operator later requested:
  "Give all scenario answers in the initial prompt". Confirmed replacement: include the complete same
  frozen answer card in each arm's initial prompt; do not inject answers later through an App action.
  This measures planning with scenario facts supplied, not interactive CIP interviewing. The
  fixture-only answer matcher remains an offline test utility, not the live answer channel. An
  uncovered question pauses for the human operator or stops; no real App gate is simulated. This
  replacement was confirmed in the scoped plan revision committed as
  `d46fe06c193cb80d74f5490592b56bc5692811ec`; it changes no live human gate or paid-run authority.
- **DEC-5 - Quality rule.** Operator selected "Use this quality rule (Recommended)". Freeze the
  design.md score anchors and outcome checks before execution, retain score evidence, blind labels
  where practical and expose every dimension. Test failures and regressions cannot be averaged away.
  Single-sample outcomes are descriptive; the overall comparison remains inconclusive.
- **DEC-6 - Pilot budget (confirmed scoped replacement).** The operator's
  confirmed budget was at most three individual starts and 10,000 AI credits. The operator later
  selected "Replace it with manual best-effort monitoring". Confirmed replacement: retain the 10,000
  figure as a manually observed target, not a guaranteed cap. The operator observes available
  account usage and does not authorize another start once the visible total reaches 10,000; they may
  stop sooner. If observed usage reaches 10,000 during a run, the operator stops active work through
  its supported owner. Exact trial attribution and hard enforcement are not prerequisites.
  Delayed/unattributed charges can be missed and spend may exceed the target. Report observed values
  only and mark unknowns; no automatic retry or reset. The three-start limit and separate real
  authorization remain unchanged. This replacement was confirmed in the scoped plan revision
  committed as `d46fe06c193cb80d74f5490592b56bc5692811ec`; it authorizes no paid run.
**Proposed scoped update to DEC-6 (pending final confirmation):** observe only the account-wide
total in the existing AI Credits Breakdown. The 2026-12-01 through 2026-12-13 UTC report showed
227,226.492 credits at 2026-12-13T18:11:23.337Z, so the proposed fixed soft threshold over the
period beginning 2026-12-01 UTC is 237,226.492 credits. All later account activity in that range,
including unrelated sessions, consumes headroom; this is not campaign attribution or a hard cap.
At the visible threshold, do not start again and stop active work. If the existing view is
unavailable, mark unknown and ignore this soft target; add no skill changes, tracking/control
machinery or budget-only blocker. Delayed or unattributed charges may exceed it. The three-start
limit and separate live authorization remain unchanged. This proposal is not effective until the
scoped confirmation and new committed baseline.

- **DEC-7 - Adaptation and authority.** Only a regression signal justifies proposing an adaptation;
  investigate mixed/incomplete evidence before attributing it to skills. Equal-or-better samples
  need no skill change. Use observed evidence to propose one bounded adaptation.
  A real operator selects the change before candidate edits; use a disposable revision, not automatic
  production changes or promotion. Skip the third trial if no justified authorized adaptation exists.
  Normal plan confirmation does not authorize paid trials, installations, publication or deployment.
- **DEC-8 - Benchmark-only routing and existing owners (confirmed scoped replacement).** Add the smallest
  explicit run-scoped model override through the existing native CIP/CI/autopilot/review dispatch
  owners, including the fixed App worker request. It is an opt-in benchmark exception, not a
  global alias rewrite or a new runner. Omission preserves ordinary routing exactly; malformed,
  lost or contradictory benchmark context fails before affected dispatch. Both arms use the same
  enabling implementation; no per-arm skill instruction edits. Carry the selected model to every
  measured participant, never to the independent benchmark grader. Qualify request support and
  record observed/unknown handling. Do not weaken existing native provenance, approvals or
  source admission; update affected routing contracts/tests alongside the exception.
  No shared Waza/Vally runner/accounting change, cross-host wrapper, global plugin mutation or
  repository-wide sandbox setting change. DEC-11 replaces the enforced-containment prerequisite
  with explicit host precautions; missing source/routing support still blocks live work.
- **DEC-9 - Repository baselines and later harness comparison (confirmed).** Store new, sanitized,
  self-contained campaign snapshots and reports under
  `tests/evals/results/model-harness-benchmark/<campaign-id>/` in local Git. Preserve originals;
  no overwrite, credential/account-telemetry capture or automatic push/publication. The operator
  explicitly selects one retained baseline for a new campaign. Extend this private offline report
  to read that baseline without rewriting its identity, adding it to new starts, or summing its
  spend into the new campaign. Hold skills, model selections, grading and frozen task constant
  for a harness comparison. Record observable App/runtime/tool identities and unknown provider
  details; combined changes are confounded. Changed/missing fixture or grading evidence cannot
  claim non-regression. A later campaign requires its own explicit run/budget authorization;
  copying baseline data never resets a current campaign's limits.
- **DEC-10 - Disposable benchmark projection (confirmed scoped revision).** For this benchmark only, project
  the declared CIP, CI, autopilot, CR and DR companion payloads from one explicit full Git
  revision into a dedicated disposable fixture repository's `.github/` layout. Keep the native
  publisher and its manifest/source layouts authoritative. Do not commit generated copies to the
  Skalary publisher, change normal consumer discovery, alter installed plugins/settings or revive
  the retired manager. Reuse an existing native snapshot/verification owner where its contract
  fits; keep any project layout mapping benchmark-private.
  Bind a single projection identity and load mode before measured work; preserve both on resume
  and in the result evidence. Project-mode dispatch must use demonstrably loaded project skills,
  agents and helpers for every measured role, including App child worktrees, with no silent
  fallback to installed components. Adopt no general project-copy exception. Use real App trust
  and permission decisions and the host-risk admission in DEC-11. Unsupported, ambiguous,
  mixed or changed origins stop affected live dispatch, not independent offline work. Same
  projected bytes in both initial model arms; materialize another exact revision only for a
  designated skill comparison or authorized adaptation, never to reconstruct an old harness.

- **DEC-11 - Existing host App with operator-managed precautions (confirmed scoped replacement).**
  The operator selected the host and default installed Copilot App, not an isolated guest or a
  separate installation. Retain DEC-10's pinned `.github` projection in disposable worktrees;
  "default install" names the App executable, not permission to fall back to installed skill bytes.
  No VM/Sandbox/container provisioning or host/settings/plugin changes are prerequisites.
  Remove the requirement to prove fixture-only filesystem or credential containment. Instead,
  explicitly acknowledge host-access risk at live admission, declare fixture write paths, use
  synthetic no-remote input, retain normal trust/tool approvals and active operator monitoring,
  and prohibit provider/deploy actions, host credential reads/copies and unrelated writes.
  These are procedural restrictions, not technical isolation. Do not probe real credentials.
  Restrictions cover agent-directed benchmark task operations, not normal App-owned authentication,
  model requests or runtime state. Leave those under the existing App owner and normal permissions.
  Withhold evaluator material from trial prompts/worktrees, but disclose that same-host access
  remains possible. Observed prohibited host access or evaluator leakage stops the affected trial
  and disqualifies its controlled non-regression claim; preserve its consumed start and evidence.
  Stop through the existing owner without automatic host cleanup/rollback.
  Preserve all projected-origin, explicit-role request, revision-switch, fixed-grader, task,
  three-start, manual 10,000-credit, adaptation and publication boundaries. Planning confirmation
  permits only subsequent eligible `/ci` work; setup probes and individual trials still need
  explicit operator authorization. Nine accepted steps remain historical; add offline 4.3 to align
  current guidance/tests before HUMAN 5.1. Do not resume an old journal against revised criteria.

- **DEC-12 - Version-canary evidence for the host App (confirmed scoped amendment).**
  Add a distinct, non-secret, version-specific marker to the five selected benchmark skills (CI,
  CIP, autopilot, CR and DR) and three selected agent instructions (autopilot, CR and DR). CEP and
  review-pr may remain in the projected dependency closure but are not benchmark entrypoints or
  canary-qualified roles under this scope; a flow requiring either stops for scoped review. Never
  include the expected marker in a canary prompt. The active instruction returns its marker and
  stops without file reads/tool calls, or reports unavailable. Rotate a resource's marker whenever
  its relevant instruction content changes; test two pinned revisions and reject the old marker
  against the new revision. This establishes only a limited content-version signal, not attestation.

  Use the existing true-origin path whenever genuine `ObservedOrigin` evidence exists; do not add a
  canary turn in that case. When origin evidence is unavailable, the live human gate may authorize
  a canary-only bootstrap selection/invocation inside the same fresh App context that will perform
  benchmark work. That invocation returns only the marker: no task prompt, file reads or other tool
  calls. Bind and validate the response to that active context, selected resource and exact pinned
  projection before admitting task work; continue only in that context. Never reuse it across
  contexts or resume. If the host cannot isolate the bootstrap or continue in the same context, the
  live route remains blocked. Validate through a distinct call-scoped `CanaryEvidence` path, never
  by populating `ObservedOrigin`.

  Verify actual projected-path/hash execution for every operation-required helper independently;
  neither the instruction canary nor the CI checker's own path proves execution of other required
  helpers. Keep helper requirements intact. Add a minimal retained coverage summary with confined
  evidence citations bound to resources, contexts and projection. The offline comparison report
  must treat missing, incompatible or legacy coverage as incomplete for controlled non-regression
  qualification, not as a tie or improvement. Retained descriptive evidence is not dispatch
  authority; add no generalized schema, persistent admission store or shared runner/accounting
  system. Use existing role kinds and `trialId: null`, `afterTrial: 0` for non-trial setup usage;
  do not invent a setup/canary role kind. Amounts unavailable before a trial remain unknown.

  A match supports only that expected instruction content was available to the responding context;
  it does not prove exclusive project loading, absence of installed fallback or mixed instructions,
  effective model routing, or isolation. Reject missing, mismatched, ambiguous, stale/replayed or
  known-fallback evidence; retain unknown exclusivity as unknown. Canary usage counts toward the
  existing monitored target, not the three trial starts, and receives no exception from existing
  role-call ceilings. This narrowly replaces DEC-10's requirement for observable loaded origins
  only where the host exposes none: reject known fallback, but accept that an unobservable fallback
  cannot be ruled out. It does not weaken ordinary routing or claim an App origin.

  Add offline instrumentation, context/helper validation and retained-report handling before the
  live gate, which moves from 5.1 to 6.1. The five selected skills and fallback-only canary policy
  are confirmed. Eligible plan-step implementation may proceed after the planning baseline commit;
  model-based canary requests and benchmark trials still require the separate live human gate and
  explicit authorization.

- **DEC-13 - Default installed identity for local `/ci` workers (confirmed scoped amendment).**
  For local in-context `/ci` implementation workers executing plan steps only, permit the default
  App's installed native companion packages to differ from the current publisher worktree. This does
  not apply to measured benchmark participants or canary contexts. Use the current publisher
  source's `scripts/skalary/CoordinationJournal.psm1` throughout identity capture, journal open and
  resume; do not mix it with older installed journal helpers. Record the ordered installed set
  declared for the worker and full installed payload digest, including package manifests. Its
  `NativeRevision` is empty; it does not assert equality with a worktree publisher revision or prove
  which copy the App loaded. This identity describes worker tooling only and is not benchmark source,
  origin, or canary evidence.
  Keep measured benchmark tasks bound to DEC-10's exact pinned project projection and DEC-12's
  origin/canary/helper checks. Do not update installed plugins, settings, or ordinary routing. Missing
  identity or unsupported local-App coordination still blocks dispatch. This confirmation permits
  eligible `/ci` plan-step implementation only; it authorizes no live probe, benchmark trial or
  installation change.

- **DEC-14 - Host-allocated canary context association (confirmed scoped amendment).**
  Repair the observed bootstrap ordering mismatch without changing the benchmark's required
  source evidence. When genuine instruction origins are unavailable, the separately authorized
  marker-only request may create its fresh recipient context; its actual ID need not exist
  before that invocation. Before invoking, freeze the selected resource, exact projection,
  model and non-model role settings, and the standalone trigger without the expected marker.
  Afterward, associate that exact request and response with the host-returned recipient ID
  and actual workspace, verify the pinned source there and establish the same-context
  continuation path. Reject missing or ambiguous association, known fallback, tool/task work
  during the canary, mismatched source/marker, reuse and unsupported continuation before task
  admission. Never substitute the caller ID or reconstruct an imaginary pre-start recipient.

  Retain ordinary routing, genuine-origin preference, separate helper evidence, role-call
  ceilings, real approvals and the existing unknowns about effective routing/exclusive loading.
  Native creation, inspection and same-context continuation remain the host's responsibility;
  the existing CI helpers only construct requests and validate supplied observations. No host
  adapter, new service, persistent ticket store or generalized evidence schema. Request data
  may pass through ordinary tool arguments and live owner context; validated typed evidence
  remains call-scoped, never restored from a retained record as dispatch authority.
  Do not depend on PowerShell objects surviving separate command processes. Assemble and
  consume validated evidence within one admission invocation from the original live request
  and actual host observations; a retained marker alone cannot recreate it.

  Unknown host behavior is a stop, not an asserted true capability. After implementation,
  re-pin both model arms to the same enabling revision, collect fresh qualification and keep
  historical setup distinct. No extra trial, role-call exemption, grader change or budget reset.
  The operator selected "Confirm repair with REQ-11 as Must (Recommended)" after scoped
  review and selected corrections. The affected agreement is confirmed; eligible step 5.3
  implementation follows its committed baseline. Live canary/trial authority remains separate.

## Confirmed scoped observational agreement

- **DEC-15 - Participant-observed pilot alternative (confirmed scoped amendment).**
  The operator selected "Replan an observational pilot", then
  "Use participant-side checks (Recommended)". Preserve the accepted strict startup repair
  and ordinary callers. Add one explicit benchmark-only observational selection through the
  existing source/model/request owners, with the original independently retained expectation.
  Do not infer this selection from a marker, fixture, report, missing field or agent response.
  Strict is the omitted/default route; conflicting or lost selected context stops affected work.

  Prefer genuine origins. Where unavailable, retain the exact marker-only native creation
  request and returned recipient. A matching marker and that real call boundary associate
  content availability with the recipient; a separate full-request echo is not required.
  After separate setup authorization, allow only a bounded read-only qualification continuation
  in that same recipient: observe its actual worktree/HEAD, execute the operation-required
  projected helpers, and report actual command origin/hash and results. No benchmark task,
  evaluation answers, writes, nested delegation or expected marker may be added to this setup
  operation. Full source/helper checks and an actual successful same-recipient response are
  required before benchmark work. Expected paths/hashes, imports alone or self-asserted
  completion without actual tool observations do not qualify. The owner may accept these
  participant-reported observations without independent host workspace verification or a
  complete first-turn tool-use trace; retain those assurance gaps explicitly.

  Missing host purity/isolation observations stay unknown, never true capability flags.
  Freshness/continuity use the actual native creation, returned ID and same-recipient message
  sequence; do not invent an independently observed host epoch. An in-call replay guard is
  local bookkeeping, not a claim about a hidden host epoch. Known tool/task work in the
  marker-only turn, ambiguous association, unavailable continuation, mismatched source/model,
  missing required participant observations, context replacement/resume or known fallback
  still stop. Retain full required-resource selection independently of available observations.
  Evidence remains live and call-scoped, never authority restored from saved transcripts.
  Setup continuations count under existing role-call/usage limits; if the allowance cannot
  accommodate qualification and work, stop at HUMAN 6.1 rather than invent a reset/exemption.

  The permitted result is an observational end-to-end pilot: real CIP/CI attempts and per-arm
  outcomes/grades, with explicit assurance limits. It is not strict source qualification or a
  controlled non-regression result. Keep the private comparator unchanged: do not populate
  `sourceCoveragePath` with observational evidence that could be mistaken for strict coverage.
  Retain that evidence in existing relative-cited campaign notes instead. Preserve its expected
  incomplete-source diagnostic and nonzero exit; do not present either as a passed comparison
  or a reason for another trial. Other invalid evidence remains an error. Reusable results are
  observational reference baselines, not retroactively qualified controlled baselines.

  All model/role/grader/task/harness, host precautions, real permissions, three-start,
  adaptation, spending and publication decisions remain unchanged. No new budget rule,
  tracking mechanism, shared eval API, runner, host adapter or global setting.   This agreement
  adds offline step 5.4 before HUMAN 6.1; any changed enabling bytes require a fresh common
  pin and new qualification, not reuse of the earlier canary as current authority. Final
  planning confirmation admits neither implementation dispatch nor live setup/trials by itself.
  The provisional direct-workflow contract and directly affected guidance must describe
  this explicit alternative in the same eventual implementation change.
  Final operator answer: "Confirm REQ-11 as Must (Recommended)". This confirms DEC-15 and
  the observational REQ-11 alternative with priority Must; unchanged criteria retain their
  existing semantics. Implementation dispatch and live operations still require their
  separate admissions. No old execution journal is resumed against this new baseline.

## Coordination context

Agent-reported on 2026-12-11 by the Eval migration plan session, not operator approval or proof of
delivered capability: unconfirmed 5bcf79 owns Waza-to-Vally suite/case/grader translation, scoped
runner, provisioning/auth/pins, strict task/trial/grade accounting, Fusion qualification and Waza
retirement. f98613 does not duplicate those changes. Any shared runner/report change needs explicit
ownership agreement before inclusion. Separately reported 0e0f61 owns CIP incomplete-review recovery
guidance, not eval infrastructure; a proposed adaptation touching that behavior requires coordination.

Sibling b9df62 capability findings may inform interpretation but are not a prerequisite. Pin compared
revisions so other epic children continue independently. No epic or sibling artifact is changed here.
