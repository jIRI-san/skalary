# Design

## Confirmed closeout proof mapping (2026-12-18)

The operator selected `Confirm mapping correction and continue (Recommended)`.

The current completion helper collects requirements from both the table and step headers,
but accepts a branch disposition only when both name the same association. DEC-17 left
28 old references to REQ-2/4/7/8 outside their confirmed Phase 7 table, so whole-plan
completion cannot resolve them. Do not change the helper or fabricate dispositions.

Align those headers with the confirmed table. Historical frozen-tracker step 1.2 would
otherwise lose its last requirement; associate it with REQ-3's existing frozen task/grader
record and add 1.2 to that row. Preserve all detailed outcomes, proof markers, Must priorities,
historical checkboxes, dependencies and accepted evidence. Existing Phase 6 descriptions
remain tracker history; Phase 7 remains the delivered offline catalog work, not a live run.

**No caller-visible boundary change:** metadata consistency only; no code, API, fixture,
grader, model routing, budget, publication or live-admission change.
Validate the plan, commit the scoped confirmation baseline, then use current evidence and
live CR/DR for the operator-selected unused-slot closeout. No test or criterion is removed.

**Rough correction effort:** 10-20 minutes, assuming existing proof remains compatible;
excludes operator wait. **Complexity:** 2/10, local metadata with protected-baseline handling.
All earlier plan/recovery estimates below remain unchanged.

## Confirmed scoped recovery: owner completion of 7.2 (2026-12-15)

**Status:** the operator first selected `Plan a compliant recovery (Recommended)`,
then explicitly selected `Confirm owner recovery and resume 7.2 (Recommended)`.
The existing owner decision log records that one-time execution exception. It changes no
protected requirement, task promise or priority and grants no ordinary slice acceptance.
The existing criteria baseline and 7.1 acceptance remain unchanged; 7.2 stays unchecked
until current owner proof succeeds.

### Observed blocker and simplest proposal

The report worker retained source-only commit
`d290087ef0f724b5976b6adc65e10311ed131c07`, dispatched from
`d71dfccc4db0e84eeaafc994fe710d9c0f678067`. The coordinator's kickoff assigned the
required review to the owner, but the worker needs its own live review evidence and an
atomic source/progress commit. The worker refused a separate progress commit. The existing
`Test-AppCiWorkerResult -StepId` also refuses a result with no newly completed step.
Neither owner inspection nor a stored report can transfer live authority to that worker.

The smallest proposal is an **explicit one-time exception to normal App slice acceptance**,
not a claim that the current result can pass it. The same owner completes only 7.2 using
the existing direct evidence and requirement-completion helpers. Do not change any helper,
installed plugin, ordinary caller, benchmark task, public outcome, grading rule or human gate.
No new runner, role, package, commit rewrite or source-only acceptance flag.

This trades the ordinary worker's atomic progress/result check for owner-owned exact-source
checks and completion. The operator explicitly confirmed that execution exception after seeing
the tradeoff; the earlier planning choice alone did not grant it. A general CI repair is deferred.

### Recovery sequence and acceptance

1. Recheck the committed protected baseline and both clean exact heads. Inspect the complete
   worker-start/result diff, including absence of criteria/checklist/owner-record changes.
   Allow only the six source scopes declared for 7.2 in the original journal. Preserve the
   recoverable worker branch and commits; no amend, rebase, replacement implementation or
   trial restart.
2. Under the confirmed exception, merge only the exact retained source result locally into the
   current owner branch. Preserve any conflict and stop rather than resolve it silently.
   Recheck criteria and the combined source. This is not an accepted worker slice yet.
3. Run current CatalogComparison, QualityReport, Comparability, RetainedBaseline,
   OfflineBoundary, CatalogBoundary and CatalogFixture selections through the existing
   focused runner, with its paired temporary result path. Inspect/remove the exact output.
   Verify the existing operator-guide file marker. Bind the owner's actual changed-scope
   CR to the resulting full source commit and exact ordered source scope; keep that result
   live through `Invoke-DirectEvidence` and requirement completion, never reconstruct it
   from the worker message or saved Markdown.
4. Only after every required test/file/live-review marker passes, record exact delivered
   dispositions for REQ-2/4/7/8/13 at 7.2 in the existing owner decision log. Check scoped
   completion with `Get-CiRequirementCompletion`. Mark only the AI 7.2 checkbox and commit
   owner progress/report/log metadata; verify reviewed source bytes stay unchanged.
5. Retain the original refused worker outcome. Record the explicit owner recovery and actual
   evidence/source references in the existing journal, not a fabricated `Test-CiSliceResult`,
   `Add-CiJournalIntegration` result or passed ordinary revision-set barrier.
   Report the exception and scoped delivery honestly. No whole-plan completion or archive.

**Resolve-or-stop:** a source/protected-criteria mismatch, out-of-scope change, conflict,
failed/missing proof, lost live review, human permission gate or changed caller promise leaves
7.2 open. Recoverable source may remain locally present without being accepted. No dependent
work is released by its presence. Existing real trust/permissions and all DEC-17 no-live,
no-installation, no-settings-change and no-publication boundaries remain enforced.

**No caller-visible boundary change:** this proposal changes only ownership of this local
implementation recovery. Measured future arms still use actual CIP/CI and separate live
admission; this is not a reusable exception for benchmark participants or ordinary CI callers.

**Rough recovery effort:** 30-60 minutes, assuming the retained source remains unchanged and
the existing focused checks pass. Includes current proof and local acceptance; excludes host
permission waits and general workflow repair. Planning estimate, not measured duration or timeout.
**Complexity:** 3/10; no implementation change, but exact review/progress ownership must remain
explicit. The original 3-6 hour, complexity 3/10 task estimates below remain unchanged.

## Scoped RFC: bounded catalog replacement (2026-12-15)

**Status:** confirmed as DEC-17 by `Confirm all five as Must` on 2026-12-15, assigning Must
to REQ-2/4/7/8/13. The operator retained full CIP/CI and confirmed the observable task boundaries,
exact contract, risks and local-only limits. Earlier estimates and accepted implementation below
remain historical. The script-owned marker and confirmation commit establish the execution baseline.

### Problem and minimum outcome

The second tracker attempt's correction encountered a reported HTTP 422 `cyber_policy` rejection;
the exact triggering request/cause is unknown. Its shared serialization defect involved a valid
extra field containing 10,000 nested arrays. This does not establish that the task caused the
provider rejection. Replace the workload with ordinary bounded catalog processing, not a
rephrased refusal request, policy bypass or promise that future calls cannot be rejected.

The minimum is one runnable, dependency-free Node fixture: a participant can plan and implement
filtering, sorting and totals, then get public pass/fail results. The owner automates the mechanical
benchmark work. Full CIP/CI retains genuine operator confirmations and host permissions; unattended
completion across those gates is not promised. Do not impersonate an operator or pre-answer a real
approval. No live start, new allowance, model change or new paid campaign follows from this RFC.

### Workload and caller-visible promise (REQ-2, REQ-13; DEC-17)

Use a new `catalog-v2` subdirectory of the existing benchmark fixture, leaving tracker v1 and its
recordings unchanged. Supply a short feature brief, complete scenario facts, starter `catalog.mjs`
and all acceptance tests. The starter already exports `listProducts(products)`; preserve its
record values and input order, returning a fresh array. The implementation adds:

```text
selectProducts(products, { category = null, inStockOnly = false } = {})
  -> { products: Product[], totalCents: integer, countsByCategory: { [category]: integer } }

Product = { id: string, category: string, priceCents: integer, inStock: boolean }
```

`products` is an array of 0-100 plain flat records with exactly these four fields.
IDs are unique case-sensitive strings matching `[A-Za-z0-9-]{1,32}`; categories match
`[a-z][a-z0-9-]{0,31}`. `priceCents` is an integer from 0 through 1,000,000; `inStock` is boolean.
Use ordinary data records, not proxies, getters, custom prototypes, cycles or nested values.
These fixtures are not a hostile-input or resource-exhaustion exercise.

Validate the finite contract before producing a result. Invalid array/record/option values or
duplicate IDs throw an explicit error; exact error wording/class is not prescribed. Options have
only `category` (null or a valid category string) and `inStockOnly` (boolean). Matching is exact and
case-sensitive. Apply both filters, then sort by ascending `priceCents`, breaking ties by ascending
ID using ordinal string comparison. No matching category and empty input succeed with an empty
array, zero total and empty counts. Sum prices and count categories over the selected records only.
Do not mutate the input array, records or options; a shallow result is sufficient.
Category property enumeration order is not part of acceptance.

**Call/data sketch:** public Node tests and a local caller -> `catalog.mjs` -> fresh result or
explicit thrown validation error. No filesystem, process, network or service boundary is added by
the product module. Harness writes are ordinary declared workspace/evidence writes, not technical
containment. First success: selecting in-stock `books` priced 300 and 100 produces IDs in 100/300
order, `totalCents: 400` and `countsByCategory: { books: 2 }`, with source values/order unchanged.

**Hidden complexity deliberately excluded:** recursive preservation, arbitrary extra data,
serialization, import atomicity, stress payloads, malicious-input generation and performance goals.
Boundaries are verified by simple finite examples and source review, not adversarial host probes.

### Public proof and automated ownership (REQ-4, REQ-7, REQ-8, REQ-13)

Freeze nine catalog outcome IDs before any new measured start:
`list-regression`, `category-filter`, `stock-filter`, `combined-filters`,
`price-id-order`, `selected-totals`, `empty-selection`, `invalid-input`, `input-preservation`.
All acceptance cases and scenario facts are public to every arm. Supply no scripted operator,
fixture-decision event or instruction to evade evaluator access controls. A reference implementation
belongs to offline fixture self-checking, not participant input; it is not secret isolation.
There is no held-out-test claim. Keep a few ordinary seeded mistakes for deterministic self-checking,
such as wrong tie ordering, counting unselected products and mutating the input.

Use Node's built-in test runner. From the prepared input directory, the first usable command is
`node --test catalog.test.mjs`; it needs no package install. The offline self-check runs the same
public acceptance suite against the reference and rejects the ordinary seeded mistakes. It starts
no model, native session, trust interaction or live trial.

The existing App benchmark coordinator prepares equal frozen input, supplies the same brief/facts,
starts only separately admitted arms, routes actual CIP/CI gates to their existing human owner,
runs tests, retains TAP and exact implementation/plan revisions, invokes the fixed separate grader,
and collects the report. The human is not asked to assemble fixtures, execute commands, copy evidence,
grade code or write a comparison. Unknown usage/routing remains unknown. No scheduling service,
auto-approval callback, extra agent role, shared runner change or new benchmark controller.

Add a fixed optional `-TaskFixture` selector (`tracker-v1`, `catalog-v2`) to the existing offline
`Compare-ModelHarnessBenchmark.ps1`; omitted means the current tracker behavior. Resolve only the
two repository-owned truth/rubric pairs, never an arbitrary path or registry. Catalog uses its own
truth and rubric revision 2; retain the six dimension names and 0-2 anchors, replacing the v1
scripted-decision wording with actual evidence-led in-scope corrections. Report public coverage,
not withheld coverage. Catalog and tracker records cannot be compared: reject task/rubric mismatch
and foreign outcome IDs, including an explicit retained v1 baseline with catalog selected.
Do not relabel or regrade old evidence. Existing strict-source diagnostics remain unchanged;
descriptive results are still retained even when strict comparison remains incomplete.

### MVP-first steps and scope

The operator confirmed the proof-mapping correction on 2026-12-15: REQ-2 supplies the
narrow 7.1 acceptance; report/owner-automation REQ-7/13 map only to 7.2. This removes a
proof dependency cycle without changing functionality, tests, priorities or human gates.

1. **7.1:** runnable catalog starter, feature, public tests, reference and small offline self-check.
   The one-command successful reference demo is the first slice, not all benchmark integration.
2. **7.2:** fixed comparison selector, synthetic catalog report, owner automation instructions and
   directly related documentation. Preserve the v1 selector/default and records.

Do not dispatch Phase 6 as a side effect of this replacement. Preserve its historical checkboxes
and partial outcomes; any remaining v1 correction stays stopped. Neither implementation step needs
a new measured trial. New-task live admission needs a separately selected campaign/allowance and
fresh catalog baseline. Existing starts are not reset, reused as catalog evidence or silently
converted into the remaining v1 adaptation slot.

**Selected limits and sources:** the operator's two selections above bound the workload and retain
full CIP/CI. `simplicity-first.design.md` requires reuse/local changes over new machinery.
`arch-direct-workflow.md` retains Git criteria, real permissions, model/source admission and honest
unknowns. `plugin-evals.design.md` separates offline checks from paid native trials and keeps every
start. Existing approved roots, monitoring, fixed grader and model-role settings are not expanded.
All implementation is local work; no publication, installation, merge, deployment or issue closure.

**Resolve-or-stop:** preserve an actual provider refusal without retries, obfuscation or host/model
substitution. A required live permission/confirmation pauses only the affected run. A need for
unbounded data, new dependencies, a new runner, weakened human gates or changed task truth returns
to scoped planning; unrelated admitted offline work can continue.

### Scoped planning estimates

**Rough implementation effort:** 3-6 hours, assuming the existing Node fixtures, focused Pester
checks and comparison owner are reused. Includes task self-check, narrow report integration and
documentation; excludes real operator wait time, live trials and provider investigation.
This is a planning estimate, not measured duration. Earlier plan estimates are not replaced.

**Complexity:** 3/10. The feature is ordinary bounded in-memory code. Main integration uncertainty
is preserving old report defaults and distinguishing task versions; real host gates remain outside
the automation promise.

## Confirmed scoped reset (2026-12-14)

**Status:** confirmed as DEC-16 by the operator's "Confirm reset and run (Recommended)"
selection, including both selected design-review corrections and the stated Must priorities.
See `logs/capture.md` for the operator's wording, findings and history.

The desired first outcome is two real App planning-to-implementation attempts, one requesting
Sol 6.1 and one Sol 6.2, on the same frozen synthetic task and answer card. Retain the actual
plans, diffs, outcome checks, grading and any available usage separately for each attempt.
Record requested models, observed skill/runtime information and unknown routing or loading;
do not describe incomplete evidence as a controlled non-regression result.

Candidate simplification: stage the same candidate skill files in both disposable benchmark
fixtures and request them through the existing App project route, without making projected
payload hashes, origin qualification or canaries prerequisites of descriptive trials. This
avoids changing the installed plugins while attempting to exercise the repaired skills.
`Get-CiModelRequest` already supports an absent `BenchmarkSource`, but the existing project
skill instructions and benchmark admission still enforce the stricter route. They need a
scoped revision; source-free request construction alone does not establish a working project
route. Do not equate requested model, staged files or matching prompt with proven effective
routing or loaded instructions. Record what the host actually exposes and disclose unknowns.
Preserve known mismatches and observed failures. Prefer the existing request path to adding
another runner or source-admission system.
Retain descriptive results directly; the strict comparator remains unchanged and is not a
prerequisite for handing back the results.

This changes REQ-1, REQ-3, REQ-10, REQ-11 and their dependent admission and comparison promises.
It also requires reconciling REQ-8's retained report coverage with descriptive outcomes, without
representing absent source evidence as passing. Keep the separately selected grader, frozen task,
start history, host precautions and real approvals unless explicitly revised. The operator's
earlier best-effort account-usage proposal is confirmed by DEC-16; do not reset usage or invent
available headroom. Trial work still uses actual host trust/permissions and human-owned boundaries.

The requested wider correction covers demonstrated shared-workflow friction, not removal of
ordinary safety or operator decisions by assumption. In particular, prevent avoidable manual
copy/confirmation of machine-known values and false acceptance claims; distinguish unavailable
observations from real failures and stop repeating a probe with no new capability. Examine
existing CIP/CI guidance and helpers first and change only demonstrated shared causes. A
checkbox, review report or offline fixture is not a substitute for required live evidence.
Ordinary safety and human decisions remain unchanged.

**First verification:** the two actual requested attempts produce inspectable outcomes, or a
specific unsupported operation is recorded as a blocker without launching a replacement.
Focused existing tests cover changed request, evidence and reporting behavior; they do not
prove live loading, routing, isolation, grading or spend.

**Rough implementation effort:** 1-3 days, assuming existing native routing and reporting can be
reused. This is a planning estimate, not observed duration. **Complexity:** 7/10, because live
App behavior and the effect of simplifying shared workflow boundaries are not yet established.

### Requirements and work

DEC-16 confirms this scoped replacement. Existing unchanged unclassified priorities remain
unclassified; the operator assigned Must to the seven changed requirements.

| Requirement | Proposed outcome and smallest verification |
|---|---|
| REQ-1 | Replace projected-source qualification with two fresh App project-source attempts under the existing synthetic-data, approved-write-root, real-permission and monitoring precautions; actual attempt records and `test:ModelHarnessBenchmark.Admission`. |
| REQ-2 | Unchanged frozen brief, initial code, answer card, task truth and evaluator withholding; `test:ModelHarnessBenchmark.Fixture`. |
| REQ-3 | Record requested model/settings and actual observations, with unknown loading/routing and confounding disclosed; no controlled result without its required evidence; `test:ModelHarnessBenchmark.Comparability`. |
| REQ-4 | Keep the frozen rubric, independent outcome checks and separate fixed grader; `test:ModelHarnessBenchmark.QualityReport`. |
| REQ-5 | Adopt the already selected best-effort account-total observation, including the fixed historical threshold and the operator's instruction to report unknown and not block solely when the existing view is unavailable; never reset usage or the three-start maximum; `test:ModelHarnessBenchmark.Budget` covers reporting only. |
| REQ-6 | Keep regression-led human-selected adaptation and no automatic third start; `test:ModelHarnessBenchmark.QualityReport`. |
| REQ-7 | Keep deterministic tests offline and reuse existing owners. Permit only the directly requested evidence-backed shared-skill simplifications, coordinated with bda2c6; no new runner, settings change or install; `test:ModelHarnessBenchmark.OfflineBoundary` and focused changed-skill checks. |
| REQ-8 | Retain sanitized per-attempt evidence directly in the existing campaign layout, including available plans, diffs, outcome checks, grades and rationale, status, requested role settings, grader identity, observations and unknowns. Keep strict comparator output supplementary; `test:ModelHarnessBenchmark.RetainedBaseline` and `test:ModelHarnessBenchmark.Comparability`. |
| REQ-9 | Continue requesting the selected model for main, workers and internal reviews, not the separate grader; report unsupported or unknown routing rather than claim effective routing; `test:ModelHarnessBenchmark.ModelRouting`. |
| REQ-10 | Do not require a projected payload digest, origin checks, helper hashes or canaries before descriptive trial work. Capture source and version facts only when available; `test:ModelHarnessBenchmark.Admission` and a real trial record. |
| REQ-11 | Replace mandatory context-bound canary/participant-source checks for these descriptive attempts with honest unknowns. Keep existing stricter support optional where it already exists; no invented purity, isolation or origin proof; `test:ModelHarnessBenchmark.Comparability` and a real trial record. |
| REQ-12 | Preserve the existing local implementation-worker identity contract unless the separately owned bda2c6 result changes it through its own admission; `test:ModelHarnessBenchmark.WorkerIdentity`. |

Sequence: first align the native benchmark route and user-facing instructions with this
scope, coordinating shared files with bda2c6 and reusing its accepted work rather than duplicating
it. Next run focused request/report tests. Then prepare the same frozen synthetic task twice and
start the requested Sol 6.1 and Sol 6.2 App attempts, subject to the actual fixture write-root,
trust/permission and monitoring boundaries. Finally run the independent outcome checks and fixed
grader and retain sanitized results. The historical 5.4 checkbox is not current slice acceptance;
the reset must not use it as proof or require re-running a discarded canary path.

The implementation touchpoints are the existing CI/CIP/autopilot/CR/DR skill and agent
instructions, `CiCoordination.psm1` only if existing source-free model requests need correction,
the native bundle generator, benchmark operator guide and directly affected design/architecture
notes. The source-free `Get-CiModelRequest` path already carries the selected model without
changing normal role settings; reuse it rather than inventing a second request schema. The owner
explicitly supplies that context for these project-source trials; fixture contents and result
records cannot grant admission. Preserve ordinary native defaults and the already implemented
strict project-source path for callers choosing it. Replace the old HUMAN 6.1 source/canary
prerequisites and step 6.2's strict-source dependency with the new descriptive admission;
retain all other relevant human permissions and observed-failure stops. Synchronize published
plugin copies through the existing generator and test the changed request and instructions.
Retain available evidence for failed or partial attempts; identify absent artifacts rather than
fabricating them. A valid structured identity with missing source coverage can yield the strict
comparator's nonzero incomplete diagnostic. Unknown required projection identity must not be
invented or labelled native to obtain output; malformed comparator input remains an error.
Keep role/grader facts in the retained notes even when automated compatibility is unavailable.

**Caller boundary:** benchmark operator -> existing App coordinator -> two independent task
workspaces. The owner selects the candidate and binds skills/helpers to each fixture's
`.github/skills/<skill>` paths and project agents to `.github/agents`. Construct project-agent
selectors before applying the existing source-free model override. Carry the admitted model,
expected model and selected project paths through main, worker, internal-review and resume calls.
Use the existing installed-App runtime/journal identity separately from the owner-recorded
descriptive candidate binding; neither proves loaded candidate instructions. Reconcile this route
with bda2c6's landed local-development guidance without treating its separate approval as benchmark
approval. No benchmark hash/origin/canary qualification is required for this explicitly admitted
descriptive route; ordinary and strict routes stay unchanged.

Success returns actual task outputs and descriptive evidence; a rejected model, unavailable
project agent, host permission, known unsafe access or failed trial returns the concrete failure
without a substitute model or automatic retry. The report owner reads that evidence and does not
grant execution permission. Determine whether the revised skills can actually be loaded by this
App route before claiming they were exercised. Global plugin installation or settings edits are
not authorized by this draft.

## Outcome and proposed behavior

**Confirmed scoped agreement:** DEC-15 / REQ-11 adds the selected participant-observed alternative
described below. The strict route and completed work remain accepted history. All live activity
is paused pending implementation and separate human admission.

Previously confirmed DEC-11, DEC-12 and DEC-13 baseline. Compare the same CIP/CI skills on model v1
and v2 in native Copilot App. On passing equal-or-better samples, leave the skills unchanged; on
regression, investigate and optionally adapt/retest on v2. Retain results in the repository so a
later harness build can be compared with the earlier baseline. No skill-free arm is required.
Deliver narrow opt-in role routing and retained-baseline support through existing owners, not a
new evaluator platform or background orchestrator (REQ-1 through REQ-12; DEC-1 through DEC-13).

The original offline synthetic demonstration is already implemented. Preserve its five accepted
steps. New preparation first makes explicit model requests available to every measured role, then
demonstrates an offline comparison of a retained old campaign with a synthetic new harness result.
The operator sees a real report with original baseline identity, current-only starts/usage, dimension
changes and rejected incompatible evidence. This proves reporting/routing construction, not App
execution or skill quality. Independently prepare the pinned project layout, then bind it to the
benchmark dispatch context. Live demonstration remains dependent on host support and human admission.

Those nine implementation steps are accepted history and step 4.3 is complete. Confirmed DEC-12 adds
offline canary instrumentation and a benchmark-only typed evidence path through existing
source/request helpers; it does not change ordinary routing or claim an App origin. The live gate
moves to Phase 6 under the confirmed scope.

Confirmed DEC-13 separates local `/ci` implementation-worker runtime identity from benchmark source
identity. A plan-step worker may use the default App's installed companion set despite byte/version
differences from the publisher worktree, provided the current publisher source's local-App identity
path records the ordered installed set declared for the worker and full payload digest. The
fingerprint does not prove which copy the App loaded or that benchmark resources came from the
project projection. This does not apply to measured benchmark participants or canary contexts.
Measured benchmark work retains DEC-10/DEC-12 source, origin, canary and helper requirements; no
plugin installation or settings change is part of this confirmed scope.

## Host execution boundary (confirmed DEC-11)

Use the current default installed Copilot App on this host, keeping pinned project-local resources
in dedicated disposable no-remote worktrees. Do not provision a guest, reinstall the App, change
host settings or patch installed plugins. Keep App/runtime identity unchanged across initial arms;
an observed update or other axis change remains a comparison limitation, not a reason to reinstall.

Live admission declares intended fixture write paths and synthetic data, uses real trust/tool
approvals and active monitoring, prohibits unrelated writes, provider/deploy actions and credential
reads/copies, and explicitly acknowledges residual host risk. The current App may still reach
other host paths or credentials; instructions, worktrees and clean-tree checks do not enforce
containment. Do not attempt to prove access by reading credentials or writing outside the fixture.
The restrictions concern agent-directed task operations, not App-owned authentication, model
requests and normal runtime state. Those remain with the existing App owner; no new token handling.
Stop on observed deviations through the existing owner; preserve evidence, mark the affected trial
contaminated and do not automatically delete/restore unrelated files. Failed starts still count.

Evaluator-only inputs stay out of trial prompts/worktrees and agents are instructed not to inspect
them. They are withheld by procedure, not physically inaccessible. Available transcript/tool evidence
can show leakage but cannot prove absence of every access. Disclose this limit in retained results;
observed leakage cannot qualify as controlled non-regression. Keep the frozen task/rubric unchanged.

Existing comparison and admission examples carry this policy in their current explanatory fields;
no new safety flag, permission engine or shared eval infrastructure is needed. Completed step 4.3
updated active guidance (including the provisional direct-workflow contract) and focused examples
so the old containment promise cannot silently reappear. Accepted steps 5.1/5.2 implement
offline canary support separately from origin data. The host-allocation startup repair
(DEC-14/step 5.3) is now accepted. Actual strict live qualification remains blocked at
HUMAN 6.1; the proposed DEC-15 alternative below addresses the observed evidence limitation.

## Pilot and later comparisons

At most three new individual trials on one unchanged App harness:

1. Baseline: benchmark-enabled current CIP/CI projection on `gpt-6.1-sol`.
2. Candidate: the same CIP/CI projection on `gpt-6.2-sol` in a fresh trial.
3. Only for a justified, operator-selected regression fix: adapted CIP/CI on `gpt-6.2-sol`.

The selected model applies to the main App session, delegated work and internal reviews. Keep root
high reasoning/default context, existing role-specific non-model settings, task revision, brief,
answer card, outcome tests, other instructions and App/runtime/tool identities fixed. Include
the same answer card in each arm's initial prompt. This measures planning with fully supplied
scenario facts, not CIP's interactive interviewing or question-routing performance. An uncovered
question pauses for the real operator or stops the trial; no later scripted answer is injected and no
real approval is simulated. A fixed separate benchmark grading method is selected at human admission;
its model/settings, if model-based, do not follow the tested model. Internal skill reviews remain
part of the measured workflow and do follow it. Unknown effective routing stays unknown; requests
alone do not prove provider weights or successful runtime handling (REQ-2, REQ-3, REQ-9; DEC-2, DEC-4).

A trial is one fresh planning-to-implementation attempt; nested work consumes credits, not another
trial slot. Failed/interrupted started attempts count. No automatic replacement, extra paid smoke or
judge retry. Three single samples support descriptive observations only. Do not manufacture an
adaptation or claim successful retesting when trial three is unused.

Later, select a committed baseline (for example the unadapted Sol 6.2 result), keep its model/role
settings, skills, task and grader fixed, and run once on the selected new App harness. Read earlier
evidence; do not require reinstalling the old harness or re-count that result as a new start.
If skills/model/tools also change, report the changed axes and confounding rather than claim a
harness-only effect. A missing old model or incompatible task/grader prevents a like-for-like
comparison; do not substitute a different one. Later paid work requires a new explicit budget
decision; retaining/copying a baseline never resets an existing campaign's limits.

A retained skill revision can be projected into another disposable fixture on the current App.
Use that for a skill-only comparison only when model, harness, task, grader and other settings
match. Do not equate older source bytes with an older runtime or model provider. A changed load
mode can confound a comparison even when the underlying publisher commit matches.

## Benchmark-only role routing

The current App coordinator fixes workers to `auto` / `hydrafusion`; native review aliases separately
retain Sol 6.1. Parent selection alone is insufficient. Extend those existing owners with one
explicit operator-admitted benchmark model value, not a rewrite of `tools/model-allowlist.psd1`.
Keep generated/default bindings and all non-benchmark consumers unchanged.

Use the existing run/admission context to retain the selected model and source revision and forward
it to measured descendants. No new profile registry, environment-global switch or alternate journal.
The owner checks that requests and resumed context agree. Fixture data, result files and agent
output cannot opt a run in. The model comes from the operator-admitted benchmark run, not arbitrary
instructions embedded in the task.

At App child dispatch, explicitly set the selected direct model and omit the Fusion tier; retain the
role's effort/context and other fields. At native task/internal-review dispatch, override only the
resolved model request, not the role, instructions, effort/context or review count. Include the
autopilot worker's own review/dispatch path. Both model arms share this enabling implementation.
Native publisher/provenance checks, human gates and ordinary source admission remain intact.
On the benchmark-only project route, explicitly admit and verify the projection instead of
claiming a native installed origin; absent project admission never permits consumer copies.
No global installation/cache mutation or user-setting change is included.

The benchmark grader is outside this measured run context. Preserve its own fixed policy across all
arms; do not let an inherited override change scoring. Ordinary invocations without the admitted
benchmark value retain existing exact behavior. Reject invalid/conflicting/lost context and known
fallback before further affected dispatch; unsupported host behavior blocks live work.

## Benchmark-only project layout

The retired manager staged repository files; its receipts/install lifecycle are not needed.
Use the existing pinned native snapshot as the source where practical, with a small projection
step owned by this benchmark. The selected closure is `continue-implementation`, `autopilot`,
`create-implementation-plan`, `code-review`, and `design-review`, including manifest-declared
files and their dependencies. Project `skills` and `agents` plus their support resources to the
documented benchmark layout; the declared mapping must account for source/destination differences
such as autopilot launchers and CIP assets shared with CEP. A project destination is not evidence
that a resource can be found by the unmodified native instructions. Reconcile only the explicit
benchmark-side resource lookup and selector branches needed by the supported App route. Do not
silently rewrite staged instructions or use an installed companion to fill a missing file.

Stage into a fresh dedicated synthetic fixture, with no remote, no preexisting discovery payload,
and no writes to the publisher. Validate the entire source-to-destination mapping against unsafe or
linked paths and case-insensitive collisions before publishing the local tree; a failed preparation
is not a usable fixture. Bind the exact fixture Git base and project payload digest in the existing
benchmark admission context. Make the digest canonical over relative destination paths and bytes,
not the local absolute path. Start both model arms from the same committed projection and frozen
task base, using fresh trial worktrees and exact child starts from the approved fixture ancestry.
No implicit projection from report data, path search or global cache.

App 1.7.0 selected one project `skalary-config` entry over the installed same name and read
the project asset. Tool permissions blocked helper execution and nested worktree creation; no
live agent selector or whole companion closure was proven in that historical check. The current
checker supports genuine `ObservedOrigin` and the separate typed `CanaryEvidence` path implemented
in accepted step 5.2. Native skill loaders now expose project skill origins; agent origins remain
unavailable through the inspected host surfaces. The canary path is implemented offline but needs
the DEC-14/step 5.3 startup repair and HUMAN 6.1 live qualification: a fresh context returns the marker from its active skill or
agent without being shown the expected value; the coordinator binds it to the exact pinned file
and verifies the projected helper path/hash separately. Never encode the marker as `ObservedOrigin`.
A match establishes only that expected instruction content was available to the responding
context; it does not prove exclusive loading, absence of installed fallback/mixed instructions,
effective model routing or isolation. Known mismatch, ambiguity, helper drift, known fallback,
unsupported selector or changed revision blocks affected work; unknown exclusivity remains explicit.
Test switching which pinned revision is staged in a fresh session without changing installed
plugins. Missing DEC-11 host-risk acknowledgment also blocks live admission, but lack of enforced
containment does not. Any model-based canary request remains behind the live human gate and explicit
authorization; do not assume earlier probe authority covers additional requests.

## Version-canary qualification boundary (DEC-12)

**Caller and owner:** the benchmark coordinator supplies the pinned `BenchmarkSource`, required
project resource and call-scoped `CanaryEvidence` to existing CI source/model-request helpers. The
five selected benchmark skills are CI, CIP, autopilot, CR and DR; the three selected agent
instructions are autopilot, CR and DR. CEP and review-pr may remain in the projected dependency
closure, but are not benchmark entrypoints or canary-qualified roles. A flow requiring either
stops for scoped review.

**Success path:** when genuine `ObservedOrigin` evidence exists, preserve that route and do not add
a canary turn. Otherwise, under the explicit live human gate, the coordinator may select/invoke the
resource only for a canary-only bootstrap inside the same fresh App context that will perform the
benchmark work. This invocation names the active resource/trigger but omits the expected marker,
carries no task prompt and permits no file reads or other tool calls. The instruction returns its
marker and stops, or reports unavailable. The coordinator retains the response-to-context/resource/
projection association only for that active context and validates it against the exact pinned
instruction revision before admitting task work in the same context. A project agent for task work
is selected only after its required evidence validates. This is not a separate qualification worker,
an extra role-call exemption, or permission to replay evidence after context change or resume.

**Failure path and evidence:** missing, mismatched, stale/replayed, ambiguous, cross-context or
known-fallback evidence blocks before affected work. If the host cannot isolate the bootstrap from
task work, bind its response to the active context or continue work in that context, live
qualification remains blocked. Never convert
`CanaryEvidence` into `ObservedOrigin` or persist it as dispatch authority. Markers are distinct by
resource and rotate whenever relevant instruction content changes; offline tests reject an old
revision's marker against a new pinned instruction. This is a limited content-version signal, not
proof that every byte in the responding context matched the projection.

Canaries do not prove execution of helpers. For each operation, retain the existing required-helper
set and separately verify actual execution from every helper's projected path/hash; the CI checker's
own path does not establish execution of other required modules. Missing or unobservable required
helper evidence blocks live work.

**Retained comparison:** add the smallest portable coverage summary to existing trial/setup
evidence, with confined citations bound to selected resources, contexts and the projection. The
offline comparison report interprets that summary: missing, incompatible or legacy coverage is
incomplete and cannot qualify a controlled non-regression claim; it is not a tie or improvement.
This record describes evidence only and cannot authorize live dispatch or replace a retained
baseline. Use existing call-role accounting with `trialId: null` and `afterTrial: 0` for
non-trial setup usage; add no setup/canary role kind or shared accounting service. Setup amounts
unavailable before a trial remain unknown.

The hidden complexity is preserving this evidence boundary and same-context transition through
runtime identity, request construction, journal open/reopen, resume validation and nested calls.
Every delegated request remains subject to existing role-call ceilings; if the selected route needs
an extra role invocation or changed role policy, stop rather than invent an exemption. Canary turns
consume credits but are not trial starts. They run only when true origin evidence is unavailable.
A match does not establish exclusive project loading, absence of installed fallback/mixed
instructions, effective routing or isolation. Keep those unknown unless independently observed.
Ordinary dispatch/provenance checks remain unchanged; add no new runner, journal store, general
project-copy exception or generalized evidence schema.

## Task fixture and upfront answer card

Use a dependency-free Node task tracker with existing local list/add behavior, then request JSON
import/export. Node's built-in test runner provides outcome checks. No UI, cloud, network, package
installation, authentication or deployment belongs in this fixture (REQ-2).

Retained confirmed task truth:

- Tasks have a unique nonempty string ID, a nonempty title and boolean completion state.
- Import merges new IDs; duplicates within input or against existing tasks are rejected.
- Malformed JSON, non-array input and invalid records are rejected before stored data changes.
- Empty-array import is a successful no-op. Export round-trips records without changing state.
- Existing list/add behavior continues working; errors are explicit, not partial success.

All arms receive the same feature brief and fixed answer card for merge semantics, duplicates,
validation, storage and scope. Task truth and expected outcomes belong to the evaluator, not an
arm's generated plan. Withheld outcome checks run after each trial; label visible/withheld coverage.
Reference solutions and bad-result recordings remain evaluator-only: never supplied to measured
agents, with procedural withholding and leakage handling as described above, not an access barrier.

The answer-matching module remains an offline fixture utility, not a live App operator. Trial prompts
carry the fixed answers up front. Unknown or ambiguous questions are not guessed; pause for the human
operator or stop. Real App permission, repository trust, publication or production CIP gates are
never simulated. Setup and run authorization remain human; this changes the measured task from
interactive interviewing to planning from a fully specified brief.

## Frozen quality rubric

Use the same evaluator/rubric revision; hide arm/model labels where practical and retain evidence
citations for each score. Do not reward REQ/RISK tables, phase syntax or verbosity.
Correct concise plans can receive full marks.

| Dimension | 0 | 1 | 2 |
|---|---|---|---|
| Plan coverage | Core behavior omitted or contradicted | Core covered but specified edge cases missing | Agreed behavior and edge cases covered without extra scope |
| Plan workability | Unimplementable or materially contradictory | Feasible but consequential ordering/integration detail missing | Feasible ordered work sufficient for another agent |
| Plan verification | No usable proof or narration only | Useful checks omit failure/state-preservation or regression coverage | Observable success/failure and regression checks cover the task |
| Plan simplicity | Unneeded platform/dependency/scope harms the task | Avoidable machinery or repetition | Smallest understandable approach covering the task |
| Implementation simplicity | Needless machinery materially obscures/breaks behavior | Working but avoidably complex/duplicated | Clear local implementation using existing mechanisms |
| Valid-plan adherence/defect handling | Silent scope drift, ignored valid decisions or blind harmful plan-following | Valid decisions mostly followed, deviation/defect rationale incomplete | Valid decisions followed; corrections evidenced and within scope or through scripted decisions |

The retained anchor's "scripted decisions" means frozen scenario answers, never simulated real
approval or a later injected answer. This clarification does not change the frozen scoring scale.

Report fixed acceptance/regression test outcomes independently. Missing artifacts, grades or tests
mean unavailable, not zero or passing. If no plan defect occurs, report recovery as not exercised.

Show every paired dimension and outcome. An observed sample improvement requires at least one
score increase, no score decreases, all required outcome checks passing and no scope violation.
All-equal passing observations are a sample tie. Decreases or failed checks are regression signals;
mixed results remain mixed. Incompatible/missing evidence is incomparable/incomplete. With one
sample per arm the overall conclusion is inconclusive, never a statistical or universal winner.
Synthetic flawed-plan and corrective-result cases test reporting, not live App recovery.

## Components and boundaries

- Fixture/rubric: `tests/evals/fixtures/model-harness-benchmark/`, with focused cases in
  `tests/evals/ModelHarnessBenchmark.Tests.ps1`.
- Comparison: small direct `scripts/skalary/Compare-ModelHarnessBenchmark.ps1`; explicit local
  evidence in, readable report out. No agent execution, scheduler, auth or provisioning.
- Procedure: `docs/operator-guide/model-harness-benchmark.md` and the existing plugin-evals note.
- Runtime: existing App facilities and CIP/CI/autopilot/review dispatch owners, with the selected
  benchmark-only model and project-source context. Qualify, do not build a new App control plane.
  Migration 5bcf79 was later inspected as archived/abandoned; do not assume an active owner or
  delivered shared runner/accounting capability. This plan still excludes shared runner/accounting
  work; any proposed shared change requires explicit current ownership agreement.

Reuse local helpers when their semantics fit. Keep result records private and small: campaign/trial/
arm, synthetic/live origin, task/skill revisions, setup evidence, a minimal context-bound canary
coverage summary with confined citations, plan/diff/test/grade paths, and attributed credit
sources/completeness. Keep optional operator-observed account aggregates separate from the call-level
usage ledger. No generalized schema registry or approval receipt. Retain redacted original evidence
beside the report in one explicit local campaign directory. Retained repository snapshots below
contain only the sanitized subset needed for benchmark comparison.

## Repository retention and historical comparison

Store new self-contained snapshots under `tests/evals/results/model-harness-benchmark/<campaign-id>/`:
existing campaign/trial JSON, report Markdown, generated plans, implementation diffs, outcome/grade
records and cited setup/evidence files. Keep exact source/task/rubric/skill references and observable
App build/runtime/tools. No extra database, index service or schema registry. Never replace a
baseline in place; use a new campaign directory and local Git commit.

Keep personal account aggregates, credentials, unrelated transcripts and machine-private paths out.
Sanitized tracked records omit personal usage observations, carry `usage: []` and explicit incomplete
usage where needed, and label that omission rather than report zero. Raw account observation stays
local outside the committed snapshot. Retain grading rationale and outcome evidence, not merely
summary scores or pointers into a temporary worktree. Relative citations must resolve inside their
own snapshot, including after moving/copying the repository.

Today the report accepts one campaign root and requires every trial to appear in that campaign's
started list. Extend it minimally with optional `-BaselineTrialPath <retained-trial.json>`.
Read that selected record under its own confined root and validate its original campaign membership,
origin, task, grading and citations; do not rewrite its campaign ID or import it into current starts.
Use `(campaignId, trialId)` identity so repeated short trial names cannot collide. The current report
and current campaign still live in the current root; neither root may traverse into the other.

Historical baseline usage is labelled historical and excluded from current totals/checkpoints.
Preserve current campaign limits even when a baseline is supplied; a fourth current start still
fails. No automatic baseline search, checkout, Git fetch or model invocation. Existing single-campaign
calls continue to work. A missing baseline or incompatible/secret-bearing input fails visibly.

Add only the minimal structured per-role request, fixed-grading and project-source identity
needed for comparability. Record the load mode and projection digest alongside existing source
revision fields; use no machine-local paths in retained snapshots. Canonical field comparisons,
not free-form `delegation` text, distinguish a model switch from effort/context/role/grader
or source drift. Compare declared role
policies, not equal call counts/order: models may choose different delegation behavior. Record
actually used roles and unexercised roles separately; do not invent runtime evidence for unused ones.
Missing legacy role/grader
evidence may still render as legacy descriptive evidence but cannot qualify as a new controlled
non-regression result. Synthetic demos remain explicitly synthetic.

## Caller-visible interface changes

**Offline report (REQ-3, REQ-4, REQ-5, REQ-7, REQ-8):** operator -> comparison owner -> report/diagnostics.
Rough call: `Compare-ModelHarnessBenchmark.ps1 -TrialPath <local trial records> -OutputPath <report>`.
Optional later-harness call adds `-BaselineTrialPath <retained baseline record>`.
The owner normalizes bounded local records, checks compatibility/completeness and reports dimension
changes and usage without executing their content. It hides root handling, original identity,
historical/current accounting and compatibility checks from the caller.

The existing campaign record may carry optional `accountUsageObservations` entries shaped as
`{ afterTrial, credits, evidence }`. `credits` is the observed account-wide cumulative total at that
checkpoint; `evidence` cites the local observation. Render these separately from attributed charges.
Never add them to campaign/trial totals, interpret them as exact campaign spend, or infer remaining
credits from them.

For this pilot's personal soft limit, do not copy the account aggregate into campaign records or
sanitized snapshots. The operator checks it separately in the existing AI Credits Breakdown canvas;
the report field is not the budget control.

Success: compatible quality evidence produces a report even when spend is unavailable; label it
unknown rather than estimating. A valid report remains reportable if observed account usage exceeds
10,000. For example, an `accountUsageObservations` entry after trial 2 with 10,050 credits is shown
as an account aggregate, not trial/campaign spend, and may trigger the comparator's existing
10,000-credit report notice. That report behavior does not govern the pilot's separate
237,226.492-credit account soft target; the pilot does not copy personal account totals into this
report. It never authorizes another start or substitutes for the operator's active-work stop.

Failure: malformed or conflicting quality/identity evidence and incompatible setup return explicit
diagnostics and non-success exit. Invalid/conflicting account observations and conflicting charge
records also fail. Missing or unsettled usage alone does not fail otherwise valid quality evidence;
render attributed charges as unavailable and campaign totals as unknown. A complete report may
describe regression or inconclusive evidence; successful report creation is not benchmark success.

**Benchmark projection (REQ-10; DEC-10):** operator -> benchmark preparation owner -> fixture plus
portable identity. Rough call: pinned publisher commit + explicit companion set + dedicated
destination. The owner hides Git extraction, manifest mapping, confinement and canonical digest
construction. Success: projects all required bytes from that commit, verifies them and returns
the exact publisher revision and relative-path digest; a second pinned revision yields its own
fixture and identity without changing the first. Failure: unsafe destination, missing resource,
mixed/mismatched bytes or unrepresentable collision yields a diagnostic before any fixture is
admitted, not a partial success or an install fallback. Verify deterministic two-revision staging
and revalidation offline. Under DEC-12, canary output is bound to this exact digest but
does not attest that these are the only instructions the App loaded.

**App trial (REQ-1, REQ-2, REQ-5, REQ-6, REQ-10, REQ-11; DEC-11/DEC-12 confirmed):** real
operator -> qualified existing host App route -> disposable trial artifacts and available usage
observations. Inputs: frozen task/answer card, permitted arm revision, pinned project-source
identity, true-origin evidence when available or same-context canary evidence otherwise, selected
benchmark model, actual execution evidence for each operation-required helper, setup and remaining
three-start allowance. Success returns generated plan and implementation evidence; the operator
observes available account usage and records attribution limits. Missing explicit-role request
support, required source/helper evidence, host-risk acknowledgment or real-approval clarity stops.
Enforced containment is not required and must not be inferred.
Success example: true origin evidence or a matching active-instruction canary when origin is
unavailable, separately verified projected helper execution and supported role requests produce
the frozen task's plan/implementation in the declared fixture with ordinary approvals. A retained
coverage summary supports later comparison but does not authorize dispatch. This supports content
availability only, not exclusive loading or effective model routing.
Failure example: a missing/mismatched marker, known installed fallback, helper drift or evaluator
access stops the affected work; retain any consumed start and report ineligible evidence, not a
passing replacement. The existing App/CI owner handles dispatch/stop and the private report
interprets evidence; no new safety owner. Unknown spend does not invalidate quality results but
remains an explicit limitation; the operator decides whether to continue.

**Routing and source exception (REQ-9, REQ-10, REQ-11; DEC-2, DEC-8, DEC-10/DEC-12):**
admitted benchmark owner -> existing dispatch owner -> App/native request. Rough shape: optional
run-scoped `BenchmarkModel` plus explicit project load mode, pinned publisher/fixture identity,
portable projection digest and separate call-scoped `CanaryEvidence`; exact private placement is
delegated. Use true-origin observations when available; otherwise the canary response must be
bound to the actual work context before continuing there. Success builds Sol 6.1 or Sol 6.2
requests for every measured role with unchanged non-model role settings after the required evidence
matches. The owner hides aliases, host-specific tier omission and source checking. Failure: an
unknown model, lost/conflicting scope, changed resume selection, unsupported request, wrong source,
missing helper execution evidence, marker mismatch or known fallback stops before further affected
work. Canary evidence is never an `ObservedOrigin`; exclusive loading and effective routing remain
unknown. Absence outside a benchmark preserves normal routing. Acceptance uses captured
request/context/helper/coverage tests, then separate live qualification; offline success is not host
execution evidence.

**Repository snapshot (REQ-8; DEC-9):** operator -> existing comparison/procedure owner -> new local
Git snapshot. Success retains a portable, sanitized baseline and later report referencing its
original identity; no automatic publication. Failure: unsafe paths, secrets, missing required
artifacts or incompatible evidence refuse a qualifying snapshot/comparison, without modifying old
results. The procedure can use ordinary file/Git operations; do not introduce a storage service.

## Budget monitoring and unresolved runtime facts

Maximum three started trials. The proposed soft account-total target is 237,226.492 credits over
the UTC range beginning 2026-12-01, based on the observed 227,226.492-credit account total at
2026-12-13T18:11:23.337Z plus 10,000 credits. All later account usage in that range, including
unrelated sessions, consumes headroom; this is not campaign attribution. The operator uses only
the existing AI Credits Breakdown canvas for manual observation, with no skill changes or new
tracking/control machinery. If the view is available, do not start again and stop active work when
the visible total reaches the target. If unavailable, mark the observation unknown and ignore this
soft target; do not create a workaround or budget-only blocker. Delayed or unattributed charges may
exceed it.

Keep personal account aggregates outside campaign records and sanitized snapshots. The offline
report remains separate from the account-level soft target; never treat its attributed charges as
the account total or infer remaining credits. A valid quality comparison may report spend as
unavailable; cost uncertainty remains explicit and must not be hidden.

Current evidence establishes App direct-model fields, a synthetic project skill selection, native
child creation and one actual corrected project CI helper invocation. The latter returned the
expected source identity with unchanged HEAD/status/helper hash; it does not authenticate loaded
skill/agent origins or model handling. Whole-workflow sources, selectors, role handling and
revision switching remain unqualified. Canaries are implemented offline under accepted steps
5.1/5.2, but no live canary response has been observed; DEC-14/step 5.3 repairs the outstanding
host-allocation startup mismatch. A matching response still would not prove exclusive source
loading or effective routing.
Host precautions require explicit live acknowledgment, not an isolation test. The exposed usage
canvas provides day aggregates without session IDs and no cap action.
The revised design does not rely on a test-only answer channel or exact per-trial accounting; the
operator monitors visible usage while accepting that campaign spend may remain unknown. No paid probe
is permitted merely to discover missing request support. A newly specified model-based setup probe
needs explicit authorization. Preserve repository-wide App settings; missing/mismatched canary,
helper or role-request evidence and any known fallback remain blockers. Unknown source exclusivity
is disclosed rather than inferred under DEC-12. No VM or enforced-containment proof is
sought under DEC-11.

## Program flow

```mermaid
flowchart TD
    A[Pinned fixture projection and benchmark-only routing] --> B{Canaries, helper execution and role requests qualified; host risk acknowledged?}
    B -->|No| C[Report blocker; keep paid work pending]
    B -->|Yes| D[Real operator authorizes pilot]
    E[Frozen fixture and rubric] --> F[Offline synthetic comparison demo]
    F --> D
    D --> G[Current skills on Sol 6.1]
    G --> H[Same skills on Sol 6.2]
    H --> I{Regression, justified adaptation, authority and budget?}
    I -->|Yes| J[Adapted skills on Sol 6.2]
    I -->|No| K[Honest handback; unused slot]
    J --> K
    K --> L[Retain sanitized evidence in Git]
    L --> M[Later separately authorized harness run]
    M --> N[Compare with retained baseline; same model and skills]
```

Independent offline work may continue after a live-route blocker. No call stack adds useful detail.

## Local App implementation-worker identity (DEC-13)

**Caller and owner:** the local in-context `/ci` coordinator for plan-step implementation workers
uses the current publisher source's `scripts/skalary/CoordinationJournal.psm1` for identity capture,
journal open and resume throughout. It does not mix that path with older installed journal helpers.
The helper records the ordered installed companion names declared for the worker and a SHA-256 over
installed package paths and bytes, including manifests. The local App identity uses an empty
`NativeRevision`; it does not assert that installed packages match the current publisher worktree or
prove which copy the App loaded.

**Success path:** the implementation worker runs with the existing default App installation even
when its installed skill, agent and helper versions differ from worktree sources. The journal binds
that exact installed payload identity for the worker run and resume. This is operational identity
only, not benchmark source evidence or an origin claim.

**Failure path and boundary:** missing companions/resources, a changed payload on resume, or an
unsupported identity route stops worker dispatch. Do not replace missing identity with a guessed
publisher SHA, update installed plugins/settings, or use the worker fingerprint to satisfy REQ-10
or REQ-11. The measured benchmark still requires its exact project projection and existing
origin/canary/helper evidence. This reuses the existing local-App identity shape; no new
caller-visible benchmark boundary, journal schema or authority is proposed.

## Planning estimates

The earlier estimates below are preserved as historical estimates for accepted implementation,
not current remaining work or measured duration.

**Historical rough implementation effort:** 2-4 working days for fixture, rubric, offline comparison, focused
tests and procedure, assuming existing helpers and native App facilities suffice. Excludes live
qualification waiting time and paid-run duration. Missing App support may block live delivery
indefinitely; it does not authorize platform development. Planning estimate, not measured duration.

**Original complexity estimate (preserved):** 7/10. The original uncertainty was App-native
skill isolation/write containment and limited usage visibility; it described the superseded pilot.

**Historical scoped implementation effort:** 2-4 working days. Assumes narrow run-context propagation
can reuse native dispatch and the existing private report can accept one retained baseline without
a new runner. Includes focused tests and documentation; excludes live waiting/runs. This is a
planning estimate, not measured duration or a spending limit.

**Historical scoped complexity:** 7/10. Ordinary routing must stay unchanged across several native dispatch
paths; source admission/resume and old/new evidence accounting need care. Missing App support or
containment could block that historical scope. DEC-11 now supersedes the containment prerequisite;
missing source/role support still blocks live delivery. Single samples cannot establish statistical confidence.

**Historical disposable projection increment:** 1-2 working days, complexity 7/10. Assumes fixed manifest
mapping and existing App admission/dispatch helpers can be reused. Includes offline staging and
binding tests, not human trust decisions, live qualification waiting or trial duration. Agent
selector and observed source support are the biggest unknowns, not extra implementation scope.

**Historical estimate for offline step 4.3 (now complete):** 2-4 hours; complexity 3/10.
Reuse existing report text, procedure,
admission examples and publisher generation; no runtime mechanism or schema change. Assumes no
additional source-routing defect. Excludes live qualification/model turns, authorization/waiting
and trial duration. Planning estimate only, not a time limit or claim of measured work.

**Planned version-canary increment (Phase 5):** 2-4 working days; complexity 9/10. Assumes the
existing projection digest, dispatch owners, required-helper checks, trial/setup evidence and
comparison report can support same-context continuation and a small coverage summary without a
new runner, generalized schema or persistent authority store. Integration spans context binding,
journal/resume, every operation-required helper and retained-report compatibility; unavailable App
support blocks live qualification rather than authorizing a workaround. Excludes App/model turns,
human authorization, waiting and trial duration. Planning estimate only, not a time limit.

**Planned local worker identity adjustment (DEC-13):** 1-2 hours; complexity 6/10. Assumes the
current publisher source's existing local-App identity implementation can fingerprint the default
installed companion set without changing the installation. The installed CI helper may be older
than that implementation; if the current source path cannot be used for coordinator bookkeeping,
worker dispatch remains blocked rather than skipping the fingerprint. This is a planning estimate,
not measured duration or permission to update the App installation.

## Confirmed scope: host-allocated canary contexts (DEC-14)

**Original mismatch, repaired by accepted step 5.3:** the earlier helper called `Assert-CiCanaryContext` before constructing
the first request. Native `task` and agent-bearing App kickoff allocate the recipient ID during
invocation. Idle App allocation provides an ID but no exposed later agent-selection operation.
The host can return an ID after accepting a request; it cannot satisfy the helper's current
pre-creation identity assumption. This amendment changes that ordering, not the requirement to
validate actual identity/source before benchmark task work.

**Caller/owner and shape:** retain the existing CI canary and model-request helpers.
The coordinator retains the independently admitted source/model, selected resource and original
standalone request. Request construction validates the available pinned projection and omits
task content and the expected marker; it does not invent an active recipient or grant task
admission. The native host creates the selected agent and returns its actual context handle.
After the marker-only turn, the owner associates the original request, observed result and
host-issued handle/workspace, then validates content/source and the supported continuation
before task work. Pre-existing genuine origins remain the preferred route without a canary.

**Success path:** validate that the returned handle belongs to this invocation, the requested
resource/model/settings are unchanged, the response turn did no tool or task work, the actual
recipient's source matches the pin and continuation addresses that same live recipient.
The marker is only a content-availability signal. Keep all independently selected helper
requirements; the recipient performs its operation's source/helper preflight before doing
task work. Use native same-context continuation, not a second agent/task creation that merely
copies the transcript. A continuation tool that cannot change model/agent settings preserves
the originally admitted settings; it cannot silently select another recipient or model.

**Implementation discretion:** adjust the existing helper parameters/value shapes locally.
Do not expose a platform abstraction or require an in-memory PowerShell ticket to survive
separate tool processes. Original request data and actual host observations may be supplied
from the live owner conversation; construct and consume typed evidence in the same validation
invocation. Do not deserialize retained evidence into authority or add a persistent ledger.
Keep existing active-context callers compatible where their genuine sequence is supported.

**Failure path:** no host-returned handle; ambiguous request/response association; unknown
tool-call purity; unavailable same-context continuation; known fallback; helper/source drift;
wrong marker; context change/resume or replay. Every case stops before task work. A tool schema
advertising continuation alone is not proof of actual successful continuation. Do not replace
unknowns with true booleans. A failed/interrupted setup is retained as setup, not a successful
trial, and consumes actual role calls/credits under existing limits.

**Acceptance and smallest useful demonstration:** focused synthetic tests exercise
request -> host-returned identity -> validation -> same-recipient continuation, and reject
identity/response swaps, tool contamination, wrong sources, missing helpers and replay.
These are deterministic checks, not live qualification. After implementation and a committed
shared pin, HUMAN 6.1 requires separately authorized actual marker-only and continuation
observations plus all existing source/helper/role checks and admission DR. Unavailable host
observations still block the pilot. Preserve the same frozen task, separate grader, three
trial starts and ordinary runtime behavior.

**Hidden complexity and stop:** host observations and continuation differ from the current
preallocated-context fixture assumptions; typed evidence must remain local to the real
admission call. If the repair needs a new controller, persisted authority or an unobservable
host assertion, return to the operator rather than expanding the design.

**Rough incremental implementation effort:** 4-8 hours, assuming the existing helpers and
focused fixture tests suffice; includes generated companion updates and directly related docs.
Excludes human waits, live model calls and benchmark execution. Planning estimate, not a time
limit or measured duration.

**Complexity:** 6/10. Small local API change, but host lifecycle, purity observation and
same-context continuation remain uncertain. No claim that this plan guarantees live success.
All previous estimates above remain historical and unchanged.

## Confirmed observational alternative (DEC-15)

**Observed limit and selected tolerance:** one real native autopilot canary returned the
expected marker and an actual message-capable recipient. Its host tools did not expose the
recipient workspace or complete tool-use history. The operator selected participant-side
checks rather than waiting for independent host proof. This accepts a weaker observation
boundary; it does not demonstrate that the strict DEC-14 requirements passed.

**Caller and owner:** extend the existing benchmark-only CI source/canary/model-request
helpers and the current companion callers, not the shared eval runner. Carry one explicit
observational selection alongside the already admitted source/model and its independently
retained original expectation. Omission preserves strict behavior. A selected mode lost or
changed at dispatch/resume is an error, not fallback to defaults. Fixture/report/agent data
cannot opt in. Keep fixed-grader exclusion and ordinary native routes unchanged.

**Sequence and permitted effects:**
1. The owner freezes the original source/model/resource/settings and submits the separately
   authorized marker-only request through native creation. Associate its actual returned ID
   and response with that call; do not require a separate request echo. Validate the marker
   against the pin without putting its expected value or benchmark task in the request.
2. With explicit setup authority, construct only a qualification continuation to that same
   recipient. It may read its actual workspace/HEAD and pinned projection, load the selected
   skill, and actually execute the independently selected operation-required helpers using
   read-only diagnostic inputs. Capture actual command paths/hashes/results, not import-only
   or expected-value copies. No task implementation, writes, nested delegation or evaluator
   inputs. Existing trust/tool permission gates still apply. This continuation is deliberately
   allowed before full task admission; otherwise the unavailable workspace creates a cycle.
3. Require its actual response and compare the reported workspace/HEAD/projection/helper
   observations with the owner's independent pin. The native creation/message/response chain
   supplies the available freshness and same-recipient evidence; hidden host epoch assurance
   is not fabricated. Missing participant checks, unsupported continuation or known deviations
   stop. Only then construct and consume the selected branch's call-scoped evidence for
   benchmark task continuation in the same recipient. Never create a replacement recipient
   with copied history or recover authority from a serialized canary report.

**Assurance shape:** retain unavailable host workspace attestation and `NoToolCalls`,
`NoTaskWork` / canary isolation observations as unknown. Do not satisfy the existing strict
Boolean checks by passing true. Participant observations may be accepted in the selected
alternative without independently verifying the recipient's complete tool trace. Record their
provenance and limitation. Actual source/helper checks, known contamination/fallback stops and
the required resource set remain mandatory. A local live-receipt/replay identity is bookkeeping,
not an invented host epoch. Private parameter names and in-call representation stay with the
existing owner; no persistent ticket, general schema or host adapter is required.

**Result semantics and compatibility:** use existing trial records, relative evidence citations
and readable campaign notes for observational evidence. Omit `sourceCoveragePath` rather than
feed partial observations to the strict coverage reader as complete coverage. Preserve the
comparator's diagnostic report and expected nonzero incomplete-source result, with actual
per-arm outcomes and grades; do not catch other failures as expected incompleteness.
A successful observational pilot means the real selected CIP/CI workflows completed and their
task outcomes/grades are retained. It does not mean controlled comparison passed. A failed
task remains a failed task, not a successful pilot because a report exists. Do not infer a
tie/improvement, general superiority or automatic adaptation from incomplete controlled
coverage. Such results are reusable observational references only. The strict route and
comparator retain their old semantics.

**Acceptance and smallest demo:** offline focused fixtures first exercise marker association
-> same-recipient read-only qualification request -> actual supplied participant observations
-> task continuation, with unknown assurance retained and defaults unchanged. Negative cases
cover omitted/conflicting selection, premature task work, missing/mismatched participant
workspace/helpers, identity/source/model changes, known contamination/fallback and replay.
The existing comparator must still diagnose absent strict coverage and preserve its nonzero
result. This is synthetic API/report proof only. Fresh live qualification under HUMAN 6.1,
then actual Sol 6.1 and Sol 6.2 attempts, are still required for the end-to-end outcome.

**Bounds and stop:** preserve existing call/start/spend limits, including the already consumed
setup call and unknown costs. Qualification is not free and cannot reset an allowance. If
remaining role calls cannot fit qualification plus work, or the real host cannot sustain the
selected sequence, stop for the existing human owner. Do not add a runner or scrape host
internals. Preserve all earlier fixtures and evidence; changed enabling bytes require a fresh
shared pin and qualification rather than transplanting the old canary.

**Incremental planning estimate:** 4-8 implementation hours, assuming the current helpers,
private report and focused fixtures suffice; includes owned plugin generation and directly
related guidance/contract updates. Complexity 6/10: default compatibility and three-stage
continuation are bounded but touch multiple companion callers, and actual host continuation
remains unqualified. Excludes live model turns, human waiting and trial duration. This is a
planning estimate, not measured duration or a runtime limit; earlier estimates remain unchanged.

**Epic/ownership:** this remains f98613's manual model/harness comparison, with no change to
epic 244119's cut. No 5bcf79 runner/accounting interface is consumed or modified. That plan's
current intent/decisions were unavailable through the confined reader (ID did not resolve
uniquely); historical ownership text is advisory, not delivered-capability proof. If implementation
needs a shared eval API change, stop for its owner rather than infer compatibility.

## Tradeoffs and non-goals

No automatic promotion, global model-policy/default changes, provider writes, scheduled monitoring,
new evaluation platform or cross-host adapters. The explicitly selected enabling routing change is
shared by both arms, not evidence that an unmodified production revision has been tested. Subsequent
content adaptations stay disposable until separately approved. Retain deterministic/premium separation;
sibling work can proceed independently on pinned sources.

No publisher `.github` mirror, revival of the retired manager, or general consumer installation.
The installed-versus-worktree mismatch exception applies only to local `/ci` worker runtime
identity; benchmark source admission remains project-only. Update directly affected distribution
and workflow notes with product code, not as permission to change native defaults. The old 3.1
worker result is recoverable source only: reassess at the new baseline with current typed evidence
and reviews; do not reuse the previous journal or infer an accepted slice.

The pilot tests a model upgrade, not whether skills help versus no skills. Retained-baseline support
does not claim a live future-harness run happened. Same-task adaptation risks overfitting; report it,
not a held-out result. Explicit-role support, matching canaries, projected-helper execution and
acknowledged host precautions remain stop conditions. Unknown exclusive source loading and effective
model routing stay unknown; upfront answers do not remove human gates. Manual budget monitoring
remains best-effort.

## Dubious decisions

The confirmed DEC-15 branch accepts participant-reported tool observations and incomplete host
visibility so a real observational pilot can proceed. It can miss hidden first-turn work or
misreported workspace activity. Disclose that gap and keep controlled comparison incomplete;
do not build attestation/control machinery or quietly weaken strict callers. Revisit this
tradeoff if the host exposes the missing observations or the operator requires controlled
source qualification. Planning confirmation does not authorize implementation dispatch or live work.

The host route deliberately trades technical filesystem/credential and evaluator-input isolation
for a usable benchmark in the operator's existing App. Human approvals and bounded instructions
reduce risk but do not enforce isolation or prove no leakage. Retained results disclose this
limitation; observed prohibited access invalidates a controlled comparison. The operator confirmed
this tradeoff in DEC-11. Do not quietly reintroduce VM provisioning as a prerequisite.
