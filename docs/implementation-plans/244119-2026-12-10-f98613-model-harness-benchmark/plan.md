# f98613: Model and harness comparison benchmark
<!-- plan-id: f98613 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:0b8072059863989553c7c0642c36ea16bfb1158148589f5d131454c4629b2b7c -->
<!-- epic: 244119 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

**Confirmed scoped DEC-17 (2026-12-15):** replace future trial input with the bounded
in-memory catalog task in the current RFC. The operator selected full CIP/CI, confirmed the
observable task boundaries and assigned Must to REQ-2/4/7/8/13 with
`Confirm all five as Must`. New offline steps 7.1/7.2 are independent of unfinished historical
Phase 6 work. Preserve all earlier checkboxes/results; do not redispatch Phase 6, resume the
stopped correction, launch a new trial or reset starts through this replacement. Confirmation
covers only the affected promises and local offline work, not a new live campaign. The helper-owned
confirmation marker and baseline commit are required before implementation.

Planning state is determined by the header markers, advanced only by the installed owner after the
normal review and operator confirmation. Interview selections alone are not an execution baseline.

- [Intent and selected operator wording](assets/intent.md)
- [Domain](assets/domain.md)
- [Design and estimates](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References](assets/references.md)

**Confirmed DEC-16:** the operator authorized the two requested descriptive App trials and
the scoped skill corrections. This does not authorize an automatic third trial, installation,
settings change, publication or deployment. Preserve real host permissions and the approved
write-root boundary. New step 5.5 and HUMAN 6.1 supersede inconsistent source/canary admission
wording in earlier historical sections; offline replay never proves an actual trial.

**Confirmed scoped agreement (DEC-15):** the operator selected participant-side workspace/helper checks
with missing independent host verification and first-turn purity retained as unknown.
Pending step 5.4 implements this explicit benchmark-only alternative without weakening
strict/default callers. The accepted 5.3 repair stays checked. HUMAN 6.1 and all live work
remain pending; the selected handback is observational, not controlled non-regression.

**Confirmed baseline at DEC-11:** compare unchanged skills on Sol 6.1 and Sol 6.2 in the App, with
the selected companion revision staged in disposable `.github` worktrees and verified across
parent and child sessions. Normal native distribution stays unchanged. Retain the five
historically accepted steps; their original skill-free/Fusion wording is not pilot policy.
At that confirmation, Phase 3 stayed offline, Phase 4 added projection/source binding, and the
live steps moved to Phase 5. This history is superseded by the confirmed scoped changes below. No
prior journal is resumed against revised criteria. The offline 3.1 worker commit is recoverable
source, not accepted evidence or checklist progress.

**Confirmed scoped change (DEC-11):** use the host's existing default Copilot App installation,
keeping pinned project-local skills in disposable worktrees. No VM, Sandbox, container or separate
App installation is required. Replace enforced filesystem/credential containment with explicit
operator-managed host precautions and residual-risk disclosure. Nine completed steps remain
historically accepted; their earlier containment language is not the current live policy.
At confirmation, offline step 4.3 preceded the human gate then numbered 5.1. No trials followed
from that confirmation.

**Confirmed scoped change (DEC-12):** add version-specific canaries to
the five selected skills and three agent instructions, and use them only when true origin evidence
is unavailable. The canary turn and subsequent work must use the same fresh App context; evidence
cannot be replayed across contexts or resume. Rotate markers when relevant instruction content
changes. Verify actual execution of every operation-required helper separately, and make retained
comparison reject missing or incompatible canary coverage for controlled non-regression claims.
A match remains limited content-availability evidence, not proof of exclusive loading, absence of
installed fallback, effective model routing or isolation. Reject known mismatches/fallbacks and keep
unknowns explicit. Add offline Phase 5 before the live gate; move human admission and pilot steps to
Phase 6. Canary turns are not trial starts, but their usage counts toward the monitored target and
does not exempt calls from existing role limits. Confirmed planning permits eligible plan-step
implementation after the baseline commit. Canary requests and benchmark trials still require the
live human gate and explicit authorization.

**Confirmed scoped change (DEC-13):** local `/ci` implementation workers
may use the default App's installed companion set even when its package versions and bytes differ
from the publisher worktree. This applies to `/ci` implementation workers executing plan steps, not
measured benchmark participants or canary contexts. Record the ordered installed set declared for
the worker and its payload digest, including manifests, as local App runtime identity; this does not
assert which copy the App loaded, equality with the worktree revision, or benchmark source loading.
Use the current publisher source's `scripts/skalary/CoordinationJournal.psm1` for identity, journal
open and resume throughout; do not mix it with older installed journal helpers. Worker tools still
use the default App installation. Keep the measured
benchmark bound to the exact pinned project projection and its existing origin/canary/helper checks.
Do not update installed plugins or settings. If the installed payload identity or a compatible
local-App coordination route cannot be established, stop worker dispatch. This exception is only
for `/ci` plan-step implementation workers, not benchmark participants or canary contexts; it does
not authorize probes or trials.

## Phase 1: Qualify the boundary and freeze the task

- [x] 1.1 Establish App admission facts without paid execution (REQ-1, REQ-5, REQ-7, RISK-1, RISK-2, RISK-6, RISK-7) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** name an evidenced existing App route for per-arm skill isolation and disposable write
  containment, or report the concrete unsupported prerequisite. Record available usage visibility
  for manual best-effort monitoring; exact attribution and hard-cap enforcement are not prerequisites
  under the confirmed scoped revision. This unblocks live admission only when the remaining required
  boundaries are supported, not offline work.

  **Likely touchpoints:** existing App/native plugin interfaces, current model/configuration owner,
  operator guide qualification section, focused offline admission tests.

  **Constraints:** no paid smoke, global setting mutation, installed-cache surgery, SDK substitution
  or new budget/control-plane service. Initial prompts supply the frozen answer card; no live
  fixture-answer action is required. Coordinate shared runner changes rather than making them.

  **Verify:** `test:ModelHarnessBenchmark.Admission` covers missing skill-isolation/containment facts
  without paid execution; `review:dr` checks actual named host evidence. Its original budget-related
  assertions are superseded by step 2.3, which updates and re-runs the admission test against the
  revised manual-monitoring contract.

  **Stop/escalate when:** any live prerequisite is unsupported or unobservable. Leave live admission
  blocked; independent 1.2 and Phase 2 remain permitted after normal plan confirmation.
  </details>

- [x] 1.2 Build the frozen task, answer card, rubric and outcome checks (REQ-2, REQ-4, RISK-2, RISK-4, RISK-5) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** one runnable offline Node task tracker and exact initial task truth, a fixed scenario
  answer card for inclusion in each arm's initial prompt, independent outcome checks and
  evaluator-only synthetic/reference artifacts.

  **Likely touchpoints:** `tests/evals/fixtures/model-harness-benchmark/`,
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`.

  **Constraints:** dependency-free; freeze task, answer card and rubric before any measured run.
  Reference solutions/withheld tests stay out of agent inputs. The offline answer matcher is a
  fixture test utility only; no live answer injection or simulated authority.

  **Verify:** `test:ModelHarnessBenchmark.Fixture` proves reference success and seeded bad behavior
  rejection; `test:ModelHarnessBenchmark.ScriptedOperator` verifies the frozen card's exact offline
  entries and no-authority behavior. Use the existing focused Pester runner with these selectors and
  Node built-in tests.

  **Stop/escalate when:** proposed task truth or permitted script answers would change the confirmed
  agreement. Reconfirm affected criteria instead of making an easier fixture.
  </details>

## Phase 2: Demonstrate comparison without model calls

- [x] 2.1 Implement the small offline comparison/report owner (REQ-3, REQ-4, REQ-5, REQ-7, RISK-3, RISK-4, RISK-7) [after: 1.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** first usable end-to-end demo: explicit synthetic trial records produce a readable
  comparison with scores, outcome failures, cost completeness, cumulative usage and clear limitations.
  Invalid/incompatible evidence fails explicitly rather than passing. Step 2.3 revises the usage
  completion rule for valid quality evidence with unavailable attribution.

  **Likely touchpoints:** `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`, focused test file
  and synthetic recordings. Reuse existing suitable parsing/accounting helpers, not migration internals.

  **Constraints:** no LLM/auth/provisioning calls or build/test premium wiring. Private minimal record,
  no schema registry or general runner. Usage must be attributed, deduplicated and labelled synthetic
  or live; aggregate totals cannot impersonate per-trial evidence.

  **Verify:** `test:ModelHarnessBenchmark.Comparability`, `test:ModelHarnessBenchmark.QualityReport`,
  `test:ModelHarnessBenchmark.Budget`, `test:ModelHarnessBenchmark.OfflineBoundary`. Cover identity
  drift, mixed changes, no results, conflicting scores, failed tests, missing/duplicate usage and
  attempted fourth-trial admission. A synthetic report is not actual model-performance evidence.

  **Stop/escalate when:** required input cannot come from an existing qualified owner, or a proposed
  shared runner change overlaps 5bcf79. Report that boundary instead of adding an adapter framework.
  </details>

- [x] 2.2 Document the native procedure and demonstrate offline handback (REQ-4, REQ-6, REQ-7, REQ-8, RISK-5, RISK-7) [after: 2.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** an operator can prepare the same task, interpret the synthetic comparison and see
  precisely why a live route is admitted or blocked. Include baseline/candidate/adaptation/retest
  procedure, later setup comparison, budget accounting and publication/non-promotion boundaries.

  **Likely touchpoints:** `docs/operator-guide/model-harness-benchmark.md`,
  `docs/design-notes/architecture/plugin-evals.design.md`, report fixture.

  **Constraints:** no second-setup coverage or App/CLI parity claim. Retain task truth when generated
  plans are flawed. No unrequested seeded live trial, paid rerun or automatic candidate edit.

  **Verify:** `file:docs/operator-guide/model-harness-benchmark.md#exists`; reuse compatible current
  `test:ModelHarnessBenchmark.QualityReport` / `test:ModelHarnessBenchmark.Comparability`;
  `review:cr` checks guide/report alignment with criteria.

  **Stop/escalate when:** documentation would promise unsupported host controls or treat mock
  approvals as real authorization.
  </details>

- [x] 2.3 Align the comparison and procedure with upfront answers and best-effort usage monitoring (REQ-1, REQ-2, REQ-5, REQ-8, RISK-1, RISK-2, RISK-5) [after: 2.2] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** every arm's initial prompt includes the same complete scenario answer card; the
  comparison can report quality outcomes when exact usage attribution is unavailable, while marking
  observed, unattributed and unknown spend explicitly. The comparator's existing 10,000-credit
  notices and synthetic Budget tests describe report behavior only; they do not set or govern the
  pilot's proposed account-level soft target in REQ-5, which is checked manually outside campaign
  records at HUMAN 6.1. Optional account-usage observations appear separately from attributed call
  charges and cannot become campaign totals or remaining-credit calculations.

  **Likely touchpoints:** `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`,
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`, fixture README and synthetic `campaign.json`,
  `docs/operator-guide/model-harness-benchmark.md` and the existing plugin-evals design note.

  **Constraints:** preserve the three-start maximum, real operator approvals, skill-isolation and
  disposable-write gates, frozen rubric and all outcome checks. Never infer campaign-attributed costs
  from progress, estimates or unrelated account aggregates; never claim a soft target cannot be
  exceeded. Keep the optional observation field local and minimal; add no shared accounting service
  or general schema framework.

  **Verify:** `test:ModelHarnessBenchmark.Admission`, `test:ModelHarnessBenchmark.Budget`,
  `test:ModelHarnessBenchmark.Comparability`, `test:ModelHarnessBenchmark.QualityReport`,
  `test:ModelHarnessBenchmark.OfflineBoundary`,
  `file:docs/operator-guide/model-harness-benchmark.md#exists` and `review:cr`.

  **Stop/escalate when:** test changes would weaken missing-isolation, write-containment or real-gate
  rejection, account observations cannot be separated from attributed charges, or a valid unknown-cost
  comparison cannot be reported without misrepresenting campaign spend. This step does not authorize
  a paid run.
  </details>

## Phase 3: Prepare explicit model routing and retained baselines

- [x] 3.1 Add benchmark-only whole-workflow model selection (REQ-1, REQ-3, REQ-7, REQ-9, RISK-2, RISK-3, RISK-6, RISK-7, RISK-11) [after: 2.3] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an explicitly admitted benchmark model reaches main App requests, delegated workers
  and internal reviews without changing ordinary routes or the separate grader. First observable
  behavior: offline captured requests select Sol 6.1 or Sol 6.2 for every measured dispatch class;
  omission retains existing Fusion/direct defaults. This routing prerequisite prevents pretending
  that a parent-only model change measures the whole selected workflow.

  **Likely touchpoints:** native CIP/CI/autopilot/CR/DR skill and dispatch guidance, existing
  run/admission context helpers where used, `tests/skalary/ModelAllowlist.Tests.ps1`, focused
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`, operator guide and directly affected
  direct-workflow/model-routing architecture/design notes. Keep default policy/alias generation
  owned by `tools/model-allowlist.psd1` and its existing generator; no global alias rewrite.

  **Constraints:** one explicit run-scoped override, no registry or new runner. Same enabling
  implementation in both arms. Preserve role effort/context, native provenance, source admission,
  permissions and human gates; omit Fusion tier only on the explicit direct-model route. Carry
  selection through nested dispatch/resume; reject contradiction or lost expected context.
  This step is offline request construction only; 4.2 separately qualifies benchmark project
  loading and binds the projected sources. No paid probe or installation authority.

  **Verify:** `test:ModelHarnessBenchmark.ModelRouting` covers both model requests, normal defaults,
  internal-review/autopilot propagation, resume mismatch and grader exclusion. Preserve existing
  `test:ModelRouting.NativeDispatch` and `test:ModelRouting.FusionTierBindings` ordinary-route
  assertions. `test:ModelHarnessBenchmark.Admission` replaces obsolete skill-free rejection with
  explicit-role support while retaining containment/real-gate checks. `review:cr` and `review:dr`
  cover the changed dispatch boundary; offline requests do not prove execution or App loading.

  **Stop/escalate when:** the exception would alter normal routing, bypass native source identity,
  require a shared eval runner, or lose per-role scope.
  Preserve completed offline work and report a concrete blocked live prerequisite rather than
  silently switch to main-only testing, Fusion or CLI.
  </details>

- [x] 3.2 Compare and retain portable model/harness baselines (REQ-3, REQ-4, REQ-5, REQ-7, REQ-8, RISK-3, RISK-4, RISK-9, RISK-10) [after: 3.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** extend the private report to consume the per-role identity shape established by 3.1,
  the load mode and portable projection identity specified below, and one explicitly selected
  historical baseline. Offline end-to-end demonstration: two confined
  synthetic campaign directories produce a new-harness comparison without altering the earlier
  result or counting it as a new start/spend. Document portable sanitized repository snapshots.

  **Likely touchpoints:** `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`, existing focused
  tests/synthetic recordings, fixture README, operator guide and plugin-evals note. Document
  `tests/evals/results/model-harness-benchmark/<campaign-id>/` as the live snapshot destination;
  do not create fake live results.

  **Constraints:** optional explicit baseline input, original campaign/trial identity and citations,
  no automatic search/fetch/checkout/run. Keep each root confined, current-only budget accounting,
  strict quality/evidence validation and existing single-campaign behavior. Compare structured
  role/grader identity, not free-form labels alone. Secret-screen and omit private usage from
  tracked snapshots without inventing zero; preserve old results. No shared eval-platform changes.

  **Verify:** new `test:ModelHarnessBenchmark.RetainedBaseline` covers portable later-harness replay,
  same trial names in distinct campaigns, unchanged old files, separate start/spend accounting,
  fourth-current-start rejection, missing/cross-root/secret-bearing evidence and mixed origin.
  Reuse affected `test:ModelHarnessBenchmark.Comparability`, `test:ModelHarnessBenchmark.Budget`,
  `test:ModelHarnessBenchmark.QualityReport`, `test:ModelHarnessBenchmark.OfflineBoundary`;
  `file:docs/operator-guide/model-harness-benchmark.md#exists`, `review:cr`.

  **Stop/escalate when:** a qualifying comparison needs evidence unavailable from supported owners,
  a prior artifact must be rewritten to fit, or shared migration infrastructure would be duplicated.
  A synthetic comparison is not live model or future-harness proof.
  </details>

## Phase 4: Prepare the disposable App layout and source binding

- [x] 4.1 Materialize pinned companion resources in a disposable fixture (REQ-7, REQ-10, RISK-12, RISK-13) [after: 2.3] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** operator prepares a dedicated synthetic fixture from one local full revision using
  the five explicitly named workflow companions. Offline MVP: create two separate fixture roots
  for distinct Git revisions and show which `.github` skills, agents and resources plus portable
  digest belong to each. Neither operation installs a plugin or invokes a model.

  **Likely touchpoints:** existing native snapshot/manifest owner where suitable, a small
  benchmark-specific preparation command or helper, focused Pester and the benchmark guide.

  **Constraints:** preserve source layout for ordinary installs; validate the benchmark-specific
  project mapping against the entire required manifest closure, including helper and agent
  resources. Refuse unsafe, linked, colliding, preexisting or outside-fixture destinations.
  Use a clean committed fixture base before opening App worktrees; no automatic registration,
  config toggles, package installation, historical manager, or production `.github` files.

  **Verify:** `test:ModelHarnessBenchmark.Projection` proves exact revision selection and byte
  mapping, repeatable portable identity and negative cases without model calls; `review:cr`
  checks destination confinement and that ordinary distribution stays unchanged.

  **Stop/escalate when:** a required file cannot be represented without undeclared or conflicting
  overrides, or the destination cannot be proven to be the dedicated fixture.
  </details>

- [x] 4.2 Bind parent and child App dispatch to the projected sources (REQ-1, REQ-3, REQ-7, REQ-9, REQ-10, RISK-2, RISK-6, RISK-11, RISK-12, RISK-13) [after: 3.1, 4.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the explicit benchmark context binds the projected Git source, payload identity and
  project load mode through existing App admission/dispatch and resume. Normal plugin-qualified
  routing remains unchanged. Document the source-only App qualification to be performed at 6.1;
  the synthetic parent result is partial proof, not qualifying evidence.

  **Likely touchpoints:** existing CIP/CI/autopilot/review source checks and App coordinator guide,
  focused admission/routing tests, distribution/direct-workflow contracts and operator guide.

  **Constraints:** no plugin-qualified installed fallback in project mode; require observable
  loaded origins and same fixture input/payload across fresh worktrees. Never guess inheritance or
  accept a prompt assertion as provenance. No weakened ordinary admission, trust or tool approvals.
  Keep implementation offline and the App qualification separate from paid benchmark runs.
  Do not treat Git worktrees as a write sandbox.

  **Verify:** `test:ModelHarnessBenchmark.Admission` and `test:ModelHarnessBenchmark.ModelRouting`
  cover wrong/missing/mixed provenance, runtime request construction and resume drift;
  `test:ModelRouting.NativeDispatch` retains ordinary-route coverage. `review:dr` checks the
  projected source binding and qualification procedure. Offline tests do not clear live admission.

  **Stop/escalate when:** implementation cannot express or check the binding without weakening
  ordinary guarantees. If required App evidence is unavailable at 6.1, retain the offline work
  and hold the pilot; no changes to global plugins, worktree trust or default routing as a workaround.
  </details>

- [x] 4.3 Align admission guidance and offline reporting with the host-App decision (REQ-1, REQ-2, REQ-7, RISK-6, RISK-14) [after: 3.2, 4.2] `S`
  <details><summary>Implementation contract</summary>

  **Outcome:** the operator can use the existing host App and disposable fixture worktrees without
  being redirected to VM provisioning. The offline admission example and comparison report state
  operator-managed precautions, not enforced containment. Preserve all source/model/approval gates.

  **Likely touchpoints:** `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`,
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`, fixture README, benchmark operator guide,
  benchmark sections of the CI App coordinator guide, plugin-evals design note and the provisional
  direct-workflow contract. Use existing publisher generation only if packaged guidance changes.

  **Constraints:** no new runtime, permission engine, admission service or record schema. Do not
  change source-binding helpers, ordinary routing, host settings, installed App/plugins, existing
  fixture bytes or the frozen task/rubric. No setup probes or trials in this step. Historical
  accepted work and evidence remain intact; do not relabel old containment evidence as host proof.
  Evaluator material is withheld from prompts/worktrees and prohibited by instructions, not
  physically inaccessible on the shared host. Disclose that limitation.

  **Verify:** `test:ModelHarnessBenchmark.Admission` covers the explicitly acknowledged host
  precautions and rejects missing acknowledgment, approvals, monitoring, origins or role requests.
  `test:ModelHarnessBenchmark.QualityReport` checks the host-risk notice without granting a run;
  `test:ModelHarnessBenchmark.OfflineBoundary` remains offline. Reuse existing affected tests.
  `review:cr` checks the narrow policy change and source/default-route preservation.

  **Stop/escalate when:** the change would weaken source provenance, imply enforced containment,
  expose evaluator answers, or require shared eval infrastructure. Reconfirm that separate promise.
  </details>

## Phase 5: Add version-canary evidence for projected sources

- [x] 5.1 Add version canaries to selected projected instruction sources (REQ-11, REQ-12, RISK-12, RISK-15, RISK-17) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the five selected benchmark skills (CI, CIP, autopilot, CR and DR) and three selected
  agent instructions (autopilot, CR and DR) have distinct, version-specific markers behind an
  explicit canary-only trigger; ordinary task behavior stays unchanged. CEP and review-pr may remain
  in the projected dependency closure, but are not benchmark entrypoints or canary-qualified roles
  under this scope; a flow requiring either stops for scoped review.

  **Worker runtime identity:** a local `/ci` implementation worker may use the default App's installed
  companion set even when it differs from the publisher worktree. This applies to `/ci`
  implementation workers, not measured benchmark participants or canary contexts. Use the current
  publisher source's `scripts/skalary/CoordinationJournal.psm1` throughout identity capture, journal
  open and resume; do not mix it with the older installed journal helpers. Record the ordered
  installed companion set declared for the worker and its full payload digest, including manifests.
  This does not prove which copy the App loaded. The worker-only identity does
  not relax the measured benchmark's pinned projection, origin/canary, or helper-execution
  requirements. Do not update installed plugins or settings. If the identity or compatible local-App
  coordination route is unavailable, stop before dispatch.

  **Likely touchpoints:** the five selected plugin `SKILL.md` sources, three agent instruction
  sources, focused benchmark tests, and regenerated pinned projection fixtures.

  **Constraints:** never include the expected value in the canary prompt. The instruction returns
  its marker and stops without file reads/tool calls, or reports unavailable. Rotate a resource's
  marker whenever its relevant instruction content changes. Keep each skill below the existing
  12,000-byte limit by compacting or reusing prose; do not raise the limit. Markers are behavioral
  signals, not secrets or origin attestations. No model calls, installed-plugin edits or live probes.

  **Verify:** `test:ModelHarnessBenchmark.Canary` checks resource/version distinction, marker
  rotation across two pinned instruction revisions, rejection of the old marker under the new
  revision, trigger behavior and that the expected value is not part of the prompt;
  `test:ModelHarnessBenchmark.Projection` proves the updated source bytes are pinned and projected;
  `test:ModelHarnessBenchmark.WorkerIdentity` covers the separate installed-App identity without
  relaxing project-source admission.

  **Stop/escalate when:** the trigger would change normal skill/agent behavior or the marker cannot
  be bound to one exact projected source resource.
  </details>

- [x] 5.2 Validate context-bound canary and helper evidence in benchmark admission and retained comparison (REQ-1, REQ-3, REQ-8, REQ-10, REQ-11, RISK-2, RISK-11, RISK-12, RISK-15, RISK-16) [after: 5.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the benchmark-only admission path accepts a typed `CanaryEvidence` value separately
  from true `ObservedOrigin`. When true origin evidence exists, keep using it without an additional
  canary. Otherwise, under the explicit live human gate, allow a canary-only bootstrap selection and
  invocation of the resource solely to return its marker inside the fresh App context that will
  perform the benchmark work. This bootstrap carries no task prompt and permits no file reads or
  other tool calls. Bind and validate its response against the active context, resource and pinned
  projection before admitting benchmark work in that same context. Select a project agent for task
  work only after its required evidence validates. Reject missing, mismatched, stale, replayed or
  cross-context evidence. Preserve existing true-origin checks and ordinary routing.

  **Likely touchpoints:** `CiCoordination.psm1`, `CoordinationJournal.psm1` runtime identity,
  journal open/reopen and resume boundaries, the operation-selected helper closure, the private
  comparison report and its focused tests, and source qualification guidance.

  **Constraints:** call-scoped canary evidence is fresh per relevant App context and is not stored
  as an origin claim or persistent dispatch authority. The bootstrap is only an explicitly
  authorized canary turn, not benchmark task admission; no task work starts before evidence validates.
  Never synthesize `ObservedOrigin`. Verify
  actual projected-path/hash execution for every operation-required helper separately; a canary or
  the CI checker's own path does not prove execution of other required helpers. Retained comparison
  consumes a minimal coverage summary with confined evidence citations bound to resources,
  contexts and projection; missing, incompatible or legacy coverage cannot qualify a controlled
  non-regression result. Keep this descriptive record separate from live dispatch authority; add no
  generalized schema or shared accounting system. Record setup calls using existing role kinds and
  non-trial fields (`trialId: null`, `afterTrial: 0`); do not add a setup/canary role kind. Amounts
  unavailable before a trial remain unknown. Canary usage counts toward the monitored credit target,
  not the trial limit, and receives no exception from existing role-call ceilings. If the App cannot
  bind the canary to and continue in the same context, or required helper execution is unobservable,
  the live route remains blocked.

  **Verify:** `test:ModelHarnessBenchmark.Canary`, `test:ModelHarnessBenchmark.Admission`,
  `test:ModelHarnessBenchmark.ModelRouting` and `test:ModelHarnessBenchmark.Comparability` cover
  valid/rejected context-bound evidence, canary-only bootstrap before task-work selection, all
  operation-required helpers, and retained coverage behavior without model calls; invalid evidence
  cannot admit task work, and legacy or missing coverage is incomplete, not a tie or improvement.
  `test:ModelRouting.NativeDispatch` preserves ordinary behavior; `review:cr` checks the narrowed
  benchmark-only boundary.

  **Stop/escalate when:** the App cannot keep canary and task work in the same context, cannot bind
  evidence to that context, cannot evidence each required helper's actual execution, or supporting
  the route would require fabricating host-origin data, weakening ordinary provenance checks,
  exceeding role-call ceilings, or adding shared eval-runner/accounting machinery.
  </details>

- [x] 5.3 Align canary bootstrap with native context allocation (REQ-11, RISK-15) [after: 5.2] `M`
  <details><summary>Implementation contract (DEC-14)</summary>

  **Outcome:** existing canary helpers can construct a marker-only request before the host
  allocates its recipient, then validate actual returned context/source/response association
  before task work. Deterministic request-to-continuation fixtures are the first usable
  demonstration; actual App qualification still belongs to HUMAN 6.1.

  **Likely touchpoints:** canonical `scripts/skalary/CiCoordination.psm1`, existing source/model
  and journal consumers where signatures require it, benchmark canary tests, native companion
  generation and directly related CI/benchmark guidance and architecture/design notes.

  **Constraints:** preserve true-origin preference, exact shared source/model pins,
  operation-required helper evidence, same-context continuation, real permissions, fixed
  separate grading and existing call/trial limits. No expected marker or task content in the
  first turn. Never guess a host ID, assume purity/continuation, restore serialized evidence as
  authority or depend on PowerShell objects surviving separate tool processes. Use existing
  helpers and host tools, not a new runner, controller or persistent authority store.

  **Verify:** `test:ModelHarnessBenchmark.Canary` covers a host-issued ID arriving after
  request creation, original-request binding, successful same-recipient continuation, wrong
  identity/response/source, contaminated output, missing helper evidence, replay and unchanged
  genuine-origin callers. `test:ModelHarnessBenchmark.ModelRouting` covers unchanged role
  settings, fixed-grader exclusion and ordinary defaults. Reuse existing bounded selectors,
  regenerate only owned native payloads, and run current `review:cr` over the changed boundary.
  Synthetic host observations remain synthetic, not live qualification.

  **Stop:** the host cannot expose the required response/context/tool-use observations or
  same-context continuation; repair would need new control machinery or relaxed evidence.
  Preserve partial evidence and return to the operator. Do not advance HUMAN 6.1 from an
  offline pass. After acceptance, freeze one repaired enabling revision for both model arms
  and collect fresh live qualification rather than transplanting earlier observations.
  </details>

- [x] 5.4 Support the selected observational pilot boundary (REQ-11, RISK-15, RISK-16) [after: 5.3] `M`
  <details><summary>Implementation contract (DEC-15)</summary>

  **Outcome:** existing benchmark owners support the explicitly admitted participant-observed
  route while omitted/default and strict callers retain their behavior. The first usable
  demo is an offline marker-to-read-only-qualification-to-task sequence plus the unchanged
  incomplete-source report. It unblocks fresh human qualification, not a paid trial by itself.

  **Likely touchpoints:** canonical `scripts/skalary/CiCoordination.psm1`, existing run-context/
  journal consumers only where propagation requires it, native CI/CIP/autopilot/CR/DR callers,
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`, normal owned payload/manifest generation,
  operator guide, and directly affected design notes/provisional direct-workflow contract.
  Keep the private comparator and shared eval runner/accounting code unchanged.

  **Constraints:** retain independently expected source/model/mode and required resources.
  No task work before actual same-recipient read-only qualification and matching participant
  workspace/HEAD/helper execution observations. Do not manufacture host workspace/purity/
  isolation/epoch proof, allow known contamination/fallback, or serialize dispatch authority.
  No new controller, host adapter or capability framework. Preserve fixed grading, normal
  permissions, existing budgets and accepted source history. Observational campaign notes
  must not be supplied as strict `sourceCoveragePath`; retain the diagnostic/nonzero result.

  **Verify:** add focused `test:ModelHarnessBenchmark.ObservationalPilot` cases for the full
  permitted offline sequence and missing/conflicting mode, premature task admission, missing/
  mismatched workspace/helpers, wrong recipient/pins, known contamination/fallback and replay.
  Use `Run-UnitTests.ps1 -TestPath 'tests/evals/ModelHarnessBenchmark.Tests.ps1' -TestName
  '*test:ModelHarnessBenchmark.ObservationalPilot*'`; split into named disjoint cases if the
  existing deadline requires it. Reuse disjoint affected Canary/ModelRouting selectors for
  strict/default compatibility and `*test:ModelHarnessBenchmark.Comparability*` for unchanged
  incomplete coverage. Use existing targeted generator previews and one current changed-scope
  `review:cr`. Measure setup-through-check wall time; do not extend command deadlines.

  **Stop:** the change needs fabricated observations, a persistent authority store, a shared
  eval interface, altered ordinary routing or relaxed comparison rules. Return to this scoped
  agreement rather than expand it. After acceptance, freeze fresh common enabling bytes;
  no old canary/context is transplanted as qualification for changed source.
  </details>

- [x] 5.5 Enable the confirmed descriptive pilot route (REQ-1, REQ-3, REQ-7, REQ-8, REQ-9, REQ-10, REQ-11, RISK-2, RISK-3, RISK-12, RISK-15, RISK-16) [after: 5.3] `M`
  <details><summary>Implementation contract (DEC-16)</summary>

  **Outcome:** The existing App coordinator and selected skills can request project skills,
  helpers and agents for the two descriptive trials without a mandatory benchmark payload hash,
  origin check, canary or helper-hash qualification. Preserve ordinary native and optional strict
  project routes. No new runner or source-attestation service.

  **Likely touchpoints:** CI/CIP/autopilot/CR/DR native plugin instructions and existing request/
  journal owners; `tests/evals/ModelHarnessBenchmark.Tests.ps1`, normal generated payloads,
  operator guide and directly affected design/architecture notes. Coordinate shared files with
  bda2c6 and preserve its landed work. Do not install plugins or change global settings.

  **Constraints:** The explicitly admitted owner supplies the selected model, expected model and
  candidate project paths through main, worker, internal-review and resume calls. Project selectors
  must select project agents rather than silently retain plugin-qualified names. Separate installed
  runtime/journal identity from candidate source observations; neither proves loaded instructions.
  Preserve grader exclusion and all role settings. Report unknown origin, routing and isolation.
  Strict comparison and the existing comparator remain unchanged; retain per-attempt evidence
  directly, including partial results. The historical 5.4 checkbox is not current acceptance.

  **Verify:** `test:ModelHarnessBenchmark.ModelRouting`, `test:ModelHarnessBenchmark.Admission`,
  `test:ModelHarnessBenchmark.Comparability`, `test:ModelHarnessBenchmark.OfflineBoundary` and
  focused affected skill checks; use only the two actual requested attempts for live observation.
  **Stop:** unsupported agent selection, known fallback, rejected model, source conflict, unsafe
  host access or a real permission gate. Do not substitute, retry automatically or invent proof.
  </details>

## Phase 6: Human-authorized model pilot and retained handback

- [x] 6.1 Admit the descriptive App pilot (REQ-1, REQ-2, REQ-3, REQ-5, REQ-9, REQ-10, REQ-11, RISK-1, RISK-2, RISK-6, RISK-12, RISK-14, RISK-15, RISK-16) [after: 5.5] @human `S`
  <details><summary>Human admission</summary>

  **Steps:** The operator selected "Confirm reset and run (Recommended)" for two actual trials and the
  DEC-16 soft-budget policy. Preserve the previously acknowledged residual host-access risk:
  synthetic no-remote data, evaluator withholding, active monitoring, no unrelated writes,
  credential reads/copies or provider/deploy actions. Use real host trust and tool permissions.
  The existing approved write root is `C:\Users\jiri\AppData\Local\Temp\skalary-model-harness-benchmark-f98613`;
  obtain operator approval before agent-directed writes in an App workspace outside it. Worktrees
  do not provide isolation. Use the fixed separate `gpt-6.2-sol` grader and unchanged task/rubric.
  A visible account total at the fixed 237,226.492-credit threshold stops work; if the existing
  view is unavailable, record unknown and do not block solely for the soft target. Delayed or
  unattributed usage may exceed it. Do not infer trial spend or reset the start history.

  No benchmark hash/origin/canary or purity qualification is a prerequisite. Real host permission
  decisions, the exact workspace boundary and monitoring remain human-owned. Stop on observed
  unsafe access or evaluator leakage, preserve evidence and count the affected start.
  **Verify:** actual operator admission and host permissions; no synthetic attestation.
  **Rollback:** withdraw authorization and stop active work through its supported owner; preserve
  results and already incurred usage without attempting to undo unrelated host changes.
  </details>

- [ ] 6.2 Run unchanged skills on Sol 6.1 then Sol 6.2 (REQ-2, REQ-3, REQ-4, REQ-5, REQ-6, REQ-8, REQ-9, REQ-10, REQ-11, RISK-3, RISK-5, RISK-8, RISK-9, RISK-12, RISK-15, RISK-16) [after: 6.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** Two real App planning-to-implementation attempts with the same frozen synthetic
  task, answer card, candidate skills and rubric, requesting Sol 6.1 then Sol 6.2. Retain sanitized
  plans, diffs, outcome checks, fixed-grader assessments, role requests, observed/unknown source,
  runtime and spend for each; preserve partial failures and count all starts.

  **Constraints:** Use the DEC-16 descriptive project route, not a preliminary source/canary
  qualification cycle. No automatic retry, model substitution, simulated human approval,
  production-tree implementation, push or fabricated proof. The user authorized these two
  attempts, not an automatic third. Unknown loading or routing is disclosed; no controlled
  non-regression claim follows from missing strict evidence. Stop on real permissions, known
  unsafe access, evaluator leakage or an uncovered question requiring the operator.

  **Verify:** actual retained per-arm results and independent outcome checks; `review:cr` for
  current evidence. The strict comparator is supplementary and unchanged. Missing/partial
  evidence stays explicit; unknown usage is not zero or remaining headroom.
  </details>
- [ ] 6.3 Select a regression-led adaptation or leave the slot unused (REQ-6, REQ-8, RISK-4, RISK-8) [after: 6.2] @human `S`
  <details><summary>Human adaptation choice</summary>

  **Steps:**
  1. Review the Sol 6.1 baseline and unchanged-skill Sol 6.2 result. On a qualifying passing
     tie/improvement, leave skills unchanged. For regression/mixed evidence, review its cause and
     the smallest justified adaptation; do not manufacture a change for trial three.
  2. Select its exact bounded scope for a disposable candidate revision, or decline adaptation.
  3. Review the existing account-usage view and the remaining three-start allowance; do not start
     again at 237,226.492 credits. If the view is unavailable, mark the observation unknown and
     ignore the soft target. Attribution may be incomplete and delayed charges may exceed it.

  **Verify:** the selected change has observed rationale and explicit authority, or the handback
  states no justified/authorized adaptation and leaves the third slot unused without claiming retest.

  **Rollback:** decline candidate edits; retain both earlier results. No production skill promotion
  or model-binding change follows from this choice.
  </details>

- [ ] 6.4 Measure any selected adaptation and retain honest handback (REQ-3, REQ-4, REQ-5, REQ-6, REQ-8, REQ-10, REQ-11, RISK-3, RISK-4, RISK-8, RISK-9, RISK-12, RISK-15) [after: 6.3] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** if selected and admissible, one disposable candidate revision and its final host App trial;
  otherwise an explicit unused-slot handback. Report every trial, observed or unknown spend, evidence
  limits and regression/recovery observations without statistical superiority or automatic promotion.
  Commit sanitized portable evidence and identify which unchanged-skill result can serve as a later
  harness baseline. Do not claim a future-harness comparison has already happened.

  **Likely touchpoints:** disposable candidate skills/fixture and repository campaign snapshot;
  no default model policy change.

  **Constraints:** no fourth trial or unaccounted retry. Any authorized descriptive adaptation
  follows DEC-16 without mandatory source/canary qualification; retain actual observations and
  unknowns. Preserve initial task/rubric, Sol 6.2
  execution model, grader and harness during adaptation; preserve
  current production skills. A future model/harness campaign needs its own explicit budget decision.

  **Verify:** `review:cr` inspects candidate scope and current evidence; `review:dr` checks handback
  against the selected agreement. Record visible account observations and any available attributed
  charges separately; exact review/grader attribution may remain unknown. Offline report success
  never substitutes for missing actual work or adaptation/retest. Under DEC-16, distinguish
  real planning/implementation outcomes from the controlled comparison that remains incomplete.
  Preserve strict comparator errors and identify descriptive results as observational references,
  not controlled baselines.

  **Stop/escalate when:** the selected adaptation touches another owner's scope, changes task truth,
  the operator withdraws manual-monitoring/run authority or host-risk acknowledgment, or prohibited
  host access/evaluator leakage is observed. Mark affected evidence contaminated, retain the start
  count and stop. Unsupported source/model routing is not a reason to use another model or host.
  </details>

## Phase 7: Small offline catalog replacement

- [ ] 7.1 Demonstrate the bounded catalog task end to end (REQ-2, REQ-7, REQ-13, RISK-18, RISK-19) `M`
  <details><summary>Implementation contract (DEC-17)</summary>

  **Outcome:** first runnable usable slice: a fresh catalog input can be planned/implemented,
  and `node --test catalog.test.mjs` proves the successful reference behavior. Include the
  starter, complete public acceptance suite, frozen brief/facts, reference and a few ordinary
  seeded mistakes inside this slice; no separate inventory/qualification prerequisite.

  **Likely touchpoints:** new `catalog-v2` subtree under
  `tests/evals/fixtures/model-harness-benchmark/`, focused existing
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`, directly related fixture documentation.

  **Constraints:** follow the finite flat contract in REQ-2/current RFC. Preserve tracker v1.
  Node built-ins only; no recursive/hostile-input exercise, filesystem product API, network,
  dependency install, scripted operator, native session or paid call. Public tests are the
  actual task truth, not a hidden robustness contract. No automatic Phase 6 dispatch.

  **Verify:** `test:ModelHarnessBenchmark.CatalogFixture` runs the public suite against the
  reference and rejects wrong ordering, wrong totals and mutation variants.
  `test:ModelHarnessBenchmark.CatalogBoundary` checks dependency-free offline fixture contents,
  public facts/tests and absence of an approval simulator. Use the existing focused runner:
  `scripts\skalary\Run-UnitTests.ps1 -TestPath tests\evals\ModelHarnessBenchmark.Tests.ps1
  -EvidenceTestId ModelHarnessBenchmark.CatalogFixture,ModelHarnessBenchmark.CatalogBoundary`.

  **Stop/escalate when:** the slice needs a new package/runner, unbounded inputs, real account
  operations, policy evasion or a changed caller result. Keep it open rather than weakening
  acceptance. A fixture self-check is not live source/model qualification.
  </details>

- [ ] 7.2 Integrate versioned reporting and automatic owner handoff (REQ-2, REQ-4, REQ-7, REQ-8, REQ-13, RISK-18, RISK-19) [after: 7.1] `M`
  <details><summary>Implementation contract (DEC-17)</summary>

  **Outcome:** the existing offline owner produces a synthetic catalog comparison from the
  frozen v2 truth/rubric, preserves omitted-selector tracker behavior and rejects mixed tasks.
  Existing native benchmark instructions assign setup/tests/grading/evidence/reporting to the
  coordinator, not the operator, while retaining actual CIP/CI and host human gates.

  **Likely touchpoints:** `scripts\skalary\Compare-ModelHarnessBenchmark.ps1`, existing focused
  Pester tests, catalog synthetic evidence, fixture README, benchmark operator guide and
  `docs\design-notes\architecture\plugin-evals.design.md`. No general skill-policy rewrite.

  **Constraints:** add only the fixed optional `tracker-v1`/`catalog-v2` task selector, defaulting
  to v1. Keep source checks, historic fixtures/evidence, six grading dimensions, inconclusive
  single-sample rule and all start/usage boundaries. No arbitrary fixture loader, shared runner,
  extra agent, live trial, new allowance, installation or publication. Missing strict coverage
  stays incomplete. Fresh catalog live admission/baseline is a later operator choice.

  **Verify:** `test:ModelHarnessBenchmark.CatalogComparison` proves a v2 synthetic report and
  rejects v1 records/baselines, wrong rubric and foreign outcomes. Reuse disjoint existing
  `test:ModelHarnessBenchmark.QualityReport`, `test:ModelHarnessBenchmark.Comparability` and
  `test:ModelHarnessBenchmark.RetainedBaseline` checks for v1 compatibility; select only affected
  named cases if the existing deadline requires it. Reuse CatalogBoundary proof at compatible
  source. `file:docs/operator-guide/model-harness-benchmark.md#exists`; one changed-scope
  `review:cr` checks promise/owner alignment without making a real trial an offline acceptance gate.

  **Stop/escalate when:** integration needs weakened source checks, altered historical results,
  new live authority or synthetic approvals. Retain a diagnostic/incomplete report rather than
  label old evidence a catalog baseline or claim the refusal cannot recur.
  </details>

## Validation scope

Implement proposed test IDs in the one focused Pester file; use
`scripts/skalary/Run-UnitTests.ps1 -TestPath tests/evals/ModelHarnessBenchmark.Tests.ps1`
with exact `-EvidenceTestId` selectors for affected criteria, including
`ModelHarnessBenchmark.Canary`. Keep deterministic checks offline and
within existing command deadlines. Reuse compatible current evidence, not repeated model runs.
Target five minutes total selected validation including setup; before ten minutes, explain why
shorter checks cannot provide required proof or report incomplete evidence. No deadline extension.
