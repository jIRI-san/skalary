# f98613: Model and harness comparison benchmark
<!-- plan-id: f98613 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:970cfe37fa1662a7a7268a6176dd87443e69821fad56e7ff2b34b9ef6dff7339 -->
<!-- epic: 244119 -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

Planning state is determined by the header markers, advanced only by the installed owner after the
normal review and operator confirmation. Interview selections alone are not an execution baseline.

- [Intent and selected operator wording](assets/intent.md)
- [Domain](assets/domain.md)
- [Design and estimates](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References](assets/references.md)

This plan authorizes no paid benchmark run, live probe, model binding change, installed-plugin
update, publication or deployment. Confirmed planning permits eligible `/ci` plan-step
implementation after the baseline commit and worker runtime identity capture. Live canary requests
and benchmark trials still require the human gate and explicit authorization.
First demonstration: an offline, explicitly synthetic comparison report. Real App qualification
and pilot proof remain dependent outcomes, never inferred from offline replay.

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

- [ ] 5.4 Support the selected observational pilot boundary (REQ-11, RISK-15, RISK-16) [after: 5.3] `M`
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

## Phase 6: Human-authorized model pilot and retained handback

- [ ] 6.1 Authorize a qualified App pilot (REQ-1, REQ-2, REQ-3, REQ-5, REQ-9, REQ-10, REQ-11, RISK-1, RISK-2, RISK-6, RISK-11, RISK-12, RISK-14, RISK-15, RISK-16) [after: 5.4] @human `S`
  <details><summary>Human admission</summary>

  **Steps:**
  Apply the explicitly selected REQ-11 branch. Strict qualification retains the requirements
  below. Under DEC-15, separately authorize the bounded same-recipient read-only qualification
  continuation and accept its actual participant-reported workspace/helper observations;
  independent host workspace verification and first-turn purity/isolation remain unknown.
  Require the actual successful continuation before benchmark task admission. Inspect remaining
  role-call allowance including prior setup; insufficient allowance stops, not resets.
  A source-changing 5.4 requires fresh common pins and qualification, not reuse of old authority.

  1. Through real host trust/permission gates, qualify the App's active projected sources in fresh
     parent/child worktrees, actual execution of every operation-required helper from the projected
     path/hash, and revision switching without global plugin changes. For the five selected skills
     and three selected agent instructions, use true origin evidence when available; otherwise
     explicitly authorize one canary-only bootstrap selection/invocation inside each fresh relevant
     context before benchmark task work. That invocation may only return the marker, with no task
     prompt, file reads or other tool calls. Bind and validate the response before admitting work;
     continue only in that same context. A
     mismatch, ambiguity, stale/replayed response, unavailable marker, unsupported same-context
     continuation or unobservable required helper blocks the affected role. Do not invoke CEP or
     review-pr as benchmark entrypoints under this scope. Canary turns are setup usage, not benchmark
     evidence or trial starts, and their charges count toward the monitored target. Do not make extra
     canary requests or exceed existing role-call ceilings. Verify direct Sol requests
     for all measured roles and fixed
     projected bytes for the initial two arms. Use the existing host App,
     not a VM or separate installation. Record normal permission/trust handling and permitted
     agent-directed fixture write paths; acknowledge that these do not enforce filesystem or credential isolation.
     Use synthetic data, no remotes or provider/deploy actions; do not read/copy host credentials.
     Keep evaluator-only inputs out of prompts and measured worktrees; do not inspect them during
     a trial. Their host accessibility remains an explicit limitation, not a security guarantee.
     No skill-free isolation or repository-wide App sandbox change.
  2. Confirm frozen task/skill/grading revisions, role settings and unchanged App harness. Select
     one fixed separate benchmark grading method/model/settings, excluded from the override.
     For the proposed soft budget rule, use only the existing AI Credits Breakdown: the fixed
     account-total target is 237,226.492 credits over the UTC range beginning 2026-12-01, based on
     the observed 227,226.492-credit total at 2026-12-13T18:11:23.337Z plus 10,000. All later
     account activity consumes headroom; it is not per-trial attribution. Do not start again or
     continue active work once the visible total reaches the target. If the view is unavailable,
     mark the observation unknown and ignore this soft target; add no skill change or workaround.
     Delayed/unattributed charges may exceed it.
     Before live admission, align the operator guide with this rule. The comparator's existing
     10,000-credit notices and synthetic Budget-test expectations are separate report behavior;
     they do not represent or govern this account-level soft target. Leave comparator code,
     synthetic fixtures/tests and skills unchanged.
  3. Explicitly authorize up to three individual trials and active operator monitoring; the
     separate canary turns do not consume trial starts. No publication, installation or deployment.

  **Verify:** `review:dr` checks evidence against the selected REQ-11 branch, explicitly retaining
  observational assurance gaps rather than claiming the strict branch passed. It checks matching
  same-context canary evidence when true origin evidence is
  unavailable, actual execution of every operation-required helper, selected explicit-role requests,
  the declared host precautions and explicit residual-risk acknowledgment (DEC-11). It must not
  claim host-origin attestation,
  exclusive loading, absence of installed fallback, effective model routing or enforced containment.
  Grading is fixed separately, and the operator
  explicitly accepts the manual budget-monitoring limitations and grants run authority. An
  unavailable required boundary leaves this step pending and requires scoped CIP to change it.

  **Rollback:** withdraw authorization before spending; preserve offline work. Already incurred
  charges cannot be reversed. Stop admitted work through its supported owner, not a new trial.
  Prohibited host access (unrelated task writes, credential reads/copies) or evaluator leakage stops the trial and marks its evidence
  contaminated/ineligible for a controlled non-regression claim. Preserve evidence and report the
  deviation; do not delete or restore unrelated host files automatically.
  </details>

- [ ] 6.2 Run unchanged skills on Sol 6.1 then Sol 6.2 (REQ-2, REQ-3, REQ-4, REQ-5, REQ-6, REQ-8, REQ-9, REQ-10, REQ-11, RISK-3, RISK-5, RISK-8, RISK-9, RISK-12, RISK-15, RISK-16) [after: 6.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** up to two real App planning-to-implementation results using unchanged benchmark-enabled
  skills/harness and the selected Sol models, each with plan/diff/outcome evidence and scores.
  Retain sanitized portable snapshots in local Git. The operator may observe the account soft target
  separately in the existing credits canvas; do not copy personal account totals into campaign
  records. Exact per-trial/cumulative spend may remain unknown. Failure remains evidence, not a retry
  invitation.

  Under DEC-15, retain actual per-arm task outcomes and grades with observational evidence
  citations. Missing strict coverage remains a nonzero incomplete-comparison diagnostic, not
  a successful controlled comparison or permission to replace a started trial.

  **Likely touchpoints:** disposable trial workspaces, private local usage evidence and
  `tests/evals/results/model-harness-benchmark/<campaign-id>/`.

  **Constraints:** use qualified App worktrees with the same verified projection; use true origin
  evidence when available, otherwise perform an explicitly authorized canary-only turn inside the
  same fresh relevant context before task work, applying the selected REQ-11 branch and stopping
  on missing branch-required, mismatched or replayed evidence.
  Canary evidence is not reused across contexts or resume, is not a new role-call exemption, and
  cannot substitute for actual execution evidence for each required helper. No benchmark
  implementation in Skalary's product tree;
  only sanitized results return to it. Explicitly select the model for main/delegated/internal-review
  roles, hold other settings fixed and keep the grader unchanged. Include the answer card in each
  initial task prompt. Do not simulate later answers or real gates; do not push results.

  **Verify:** live evidence reviewed under `review:cr`; offline comparison checks current records
  using the same tested rules. Report observed usage, unavailable attribution and unexercised
  defect-handling coverage without inventing exact totals.

  **Stop/escalate when:** a real gate or uncovered question needs operator input, setup changes, the
  operator cannot continue active host-risk monitoring, the visible account total reaches
  237,226.492 credits, or the operator withdraws authority. If the existing credits view is
  unavailable, mark the soft-budget observation unknown and do not build a workaround or block
  solely for that reason. Count failed/interrupted starts; no replacement. Delayed/unattributed
  charges may exceed the soft target.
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

  **Constraints:** no fourth trial or unaccounted retry. For each fresh relevant candidate context,
  apply step 6.2's source-qualification rule: use genuine origin evidence without an added canary;
  otherwise perform an explicitly authorized same-context canary-only bootstrap before work. Count
  any canary usage toward the same monitored target. Preserve initial task/rubric, Sol 6.2
  execution model, grader and harness during adaptation; preserve
  current production skills. A future model/harness campaign needs its own explicit budget decision.

  **Verify:** `review:cr` inspects candidate scope and current evidence; `review:dr` checks handback
  against the selected agreement. Record visible account observations and any available attributed
  charges separately; exact review/grader attribution may remain unknown. Offline report success
  never substitutes for missing live qualification or adaptation/retest.
  For DEC-15, distinguish completed real planning/implementation with retained outcomes from
  the controlled comparison that remains incomplete. Preserve expected incomplete-source
  diagnostics/nonzero exit and all other errors; no tie/improvement or strict qualification
  claim follows. Identify retained results as observational references, not controlled baselines.

  **Stop/escalate when:** the selected adaptation touches another owner's scope, changes task truth,
  the operator withdraws manual-monitoring/run authority or host-risk acknowledgment, or prohibited
  host access/evaluator leakage is observed. Mark affected evidence contaminated, retain the start
  count and stop. Unsupported source/model routing is not a reason to use another model or host.
  </details>

## Validation scope

Implement proposed test IDs in the one focused Pester file; use
`scripts/skalary/Run-UnitTests.ps1 -TestPath tests/evals/ModelHarnessBenchmark.Tests.ps1`
with exact `-EvidenceTestId` selectors for affected criteria, including
`ModelHarnessBenchmark.Canary`. Keep deterministic checks offline and
within existing command deadlines. Reuse compatible current evidence, not repeated model runs.
Target five minutes total selected validation including setup; before ten minutes, explain why
shorter checks cannot provide required proof or report incomplete evidence. No deadline extension.
