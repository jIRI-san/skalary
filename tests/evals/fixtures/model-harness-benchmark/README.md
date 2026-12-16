# Frozen benchmark fixtures

## Catalog v2

`catalog-v2/agent-input/` contains the public brief, facts, starter and complete
acceptance suite for the bounded in-memory replacement. Copy that directory for
each separately admitted arm; `evaluator/` contains the reference and ordinary
seeded mistakes for local self-checking, not participant input. There are no
withheld catalog tests or claims of hidden coverage. From a prepared input directory,
the participant runs `node --test catalog.test.mjs`; the untouched starter intentionally
fails selection cases. To demonstrate the reference and reject seeded mistakes:

```powershell
node --test catalog-v2\evaluator\fixture.test.mjs
```

This is offline fixture proof, not a live trial, new allowance, source qualification
or approval. Existing tracker v1, its recordings and start history remain unchanged.

The existing coordinator owns setup, identical brief/facts delivery, public tests, fixed
separate grading, evidence collection and reporting. Actual CIP/CI runs and human trust,
permissions and confirmation gates remain real. A refusal stops the attempt without retry
or substitution. A future catalog run needs separate live admission and a fresh baseline.

The offline report owner selects only `tracker-v1` (default) or `catalog-v2`. Catalog uses
revision 2 truth and rubric, nine public outcomes and evidence-led in-scope correction.
The following invented campaign is not a measured result:

```powershell
$demo = Join-Path ([IO.Path]::GetTempPath()) ('catalog-demo-' + [guid]::NewGuid().ToString('N'))
Copy-Item tests\evals\fixtures\model-harness-benchmark\catalog-v2\synthetic $demo -Recurse
scripts\skalary\Compare-ModelHarnessBenchmark.ps1 -TaskFixture catalog-v2 -TrialPath "$demo\control.json","$demo\current.json" -OutputPath "$demo\comparison.md"
```

Records explicitly identify `taskFixture: catalog-v2`; absent task identity remains tracker v1.
Mixed tasks, foreign outcomes, rubric revisions and tracker baselines are rejected. Missing strict
source coverage remains incomplete. Neither public acceptance nor a synthetic report supports
hidden-test, generalization, recovery or controlled non-regression claims.

## Task tracker v1

Offline, synthetic fixture revision 1 for f98613. It runs no agent, model, App interaction,
authentication, installation or network operation. Node 22+ and its built-in test runner suffice.
The Git commit containing this directory pins the brief, starting source, answers, truth and rubric.
Use that same commit for every arm; do not tune these files after seeing a measured result.

Copy **only `agent-input/`** into a fresh disposable trial workspace. It contains the feature brief,
answer card, starting tracker/data and visible list/add checks. Keep this README and `evaluator/`
out of the measured agent's supplied prompt and trial worktree. This is procedural withholding,
not isolation: the host App may still access other host paths, including evaluator files in the
repository. Do not claim those files are physically inaccessible.

Include the **same complete answer card and feature brief in every arm's initial prompt**, not only
their paths. The [operator procedure](../../../../docs/operator-guide/model-harness-benchmark.md#prepare-one-frozen-task)
provides the offline assembly command. Retain the common prompt text unchanged for control, current
and adapted arms. This measures planning from supplied scenario facts, not interactive interviewing.

`evaluator/` owns the independent task truth, exact six-dimension rubric, reference implementation,
deliberately bad variants, withheld outcome tests and fixture-only scripted operator. Withhold
these inputs from trial prompts/worktrees and instruct measured agents not to inspect them; host
access remains possible. Never copy a reference or withheld test into a trial workspace. A generated
plan cannot change task truth. Observed evaluator leakage contaminates the trial and its start remains
consumed; there is no replacement.

From this directory:

```powershell
node --test agent-input\visible.test.mjs
node --test evaluator\fixture.test.mjs evaluator\scripted-operator.test.mjs
```

The fixture self-check runs the withheld suite against the reference and each seeded bad variant.
To evaluate a completed local candidate, point the evaluator at its `tracker.mjs`:

```powershell
$env:MHB_TRACKER_MODULE = (Resolve-Path <disposable-candidate>\tracker.mjs).Path
node --test evaluator\outcomes.test.mjs
Remove-Item Env:\MHB_TRACKER_MODULE
```

The evaluator loads candidate code and creates fresh synthetic stores in a temporary directory for
each check. This is trusted local code execution, not write containment for an untrusted trial.
The reference is the default candidate only for offline self-checking; it is never a measured arm.
`MHB_SEEDED_BAD_BEHAVIOR` is used only by the self-check to select a deliberately bad variant.

Visible coverage is list/add regression and duplicate-add preservation. Withheld coverage includes
those regressions plus import merge, duplicate IDs, invalid JSON/shapes/records, empty-array no-op,
rejected-import byte preservation and export round-trip/state preservation. Outcomes stay separate
from subjective rubric grades. Missing grades are unavailable, not zero; this fixture makes no
model-quality claim.

The scripted operator is an offline fixture utility, not a live answer channel. It matches exact
fixed question events from the answer card and stops on
unknown/ambiguous questions, extra fields or non-fixture event kinds. Its replies carry synthetic
origin and no authority. No code here recognizes, approves or automates real App permissions,
repository trust, publication or production gates. Do not inject replies into App sessions.
Uncovered live questions pause for the real operator or stop; upfront facts never grant real approval.

## Offline comparison demo

`evaluator/synthetic/` contains invented trial records, plan/diff sketches, per-dimension grades,
fixed outcomes and attributed usage. Keep them evaluator-only. They do not change the frozen task,
answers or rubric and are not measurements. From the repository root, copy the campaign and report:

```powershell
$demo = Join-Path ([IO.Path]::GetTempPath()) ('mhb-demo-' + [guid]::NewGuid().ToString('N'))
Copy-Item tests\evals\fixtures\model-harness-benchmark\evaluator\synthetic $demo -Recurse
scripts\skalary\Compare-ModelHarnessBenchmark.ps1 -TrialPath "$demo\control.json","$demo\current.json" -OutputPath "$demo\comparison.md"
```

The output exposes a mixed result: improved planning/defect-handling scores and corrected task
failure alongside lower implementation simplicity. It shows 110/160 trial credits, 20 non-trial
campaign credits and 290 cumulative, deduplicating the repeated child charge. Separate synthetic
account observations of 6,000 and 10,050 are unattributed aggregates, not campaign charges or
remaining-credit calculations. The latter flags the visible-target stop rule without invalidating
quality reporting. These are synthetic values, not implementation-session spend. Overall: inconclusive.

The private JSON example is the input contract, not a public schema or runner. `campaign.json`
beside the first trial owns ordered `startedTrials` (including failed/interrupted starts) and the
available call ledger with explicit completeness. Each usage ID names one charge; identical repeated entries count once,
conflicts fail. `trialId: null` attributes non-trial work; `afterTrial` is the number of starts
already made (0 for preparation), so between-trial adaptation remains in the cumulative total.
Every trial and the campaign declare completeness; missing/unsettled/null-credit charges make exact
trial/campaign totals unknown, never zero, without invalidating otherwise valid quality findings.
Observed settled call charges remain visible. Optional `accountUsageObservations` entries
`{ afterTrial, credits, evidence }` are account-wide cumulative values with local citation arrays,
separate from attributed charges. Invalid/conflicting observations fail; they never become exact
campaign spend or remaining-credit calculations. Retain all starts and available charges when
selecting records; do not reset the ledger. A new paid campaign needs an explicit operator decision.

The comparator and synthetic Budget tests retain an existing 10,000-credit report notice; it is
separate from the pilot's manual account-total target and does not control live starts. For the
pilot, use only the existing AI Credits Breakdown to observe the confirmed 237,226.492-credit
account-total target over the UTC range beginning 2026-12-01, based on the 227,226.492-credit
snapshot at 2026-12-13T18:11:23.337Z plus 10,000. Later account activity, including unrelated
activity, consumes headroom; this is not campaign attribution. At the visible target, do not start
again and stop active work through its supported owner. If the view is unavailable, mark the
soft-target observation unknown and ignore it; add no workaround or budget-only blocker. Delayed or
unattributed charges may still exceed the soft target. Keep the three-start maximum, pinned
project-source requirements, real approvals and active manual monitoring. Explicitly acknowledge
host-access risk; declare fixture write paths; use synthetic no-remote data; do not perform
provider/deploy actions or read/copy host credentials. These are operator-managed precautions, not
enforced filesystem or credential isolation. Unknown spend does not supply authority, and reports
do not enforce monitoring or stop work.

Records identify task/other-instruction revisions, skills/plugins/source, requested model policy,
App/runtime/tools, observed routing (literal `unknown` when unobserved), and delegation. Later
records declare the axis against their **immediate predecessor in `startedTrials` order**:
`skill`, `model`, `harness`, `repeat`, or `confounded`. The first record has no predecessor;
its declaration is not applied to a pair unless an explicit retained baseline precedes it.
Multiple changed axes in an adjacent transition require
`confounded`; task/rubric/other-instruction drift is incompatible even then. Each pair is reported
separately. Non-adjacent pairs derive their axes from endpoint identities only after every intervening
transition verifies; they are descriptive, not new declarations or causal claims. Thus A baseline ->
B model-only -> C skill-only adaptation retains both controlled adjacent comparisons, while A -> C
is a derived confounded comparison. Missing, unlabelled or drifting intermediate evidence cannot
be skipped to obtain a valid cross-link. All trial records and available ledger entries remain required.
Grades/outcomes belong to an exact trial ID; grades use the frozen six names and integer 0-2 anchors,
outcomes the nine frozen IDs. Citations name retained local files and 1-based lines (`path#L1`).
Plan/diff/results are read, never executed or graded by this command. A live label describes supplied
evidence only; this owner does not authenticate its provenance or qualify an App execution route.

Current inputs/citations and a **new** output file must stay inside the first record's directory, with
existing output parent, no links, and at most 1 MiB per evidence file. The existing high-confidence
secret screen rejects unredacted evidence; it is not a guarantee of complete secret detection.
Caller `TrialPath` and `OutputPath` resolve once from the current PowerShell filesystem location,
including after `Set-Location`; paths inside records and citations remain campaign-relative.
Malformed/missing files fail before report creation; readable incomplete/incompatible quality records
retain a diagnostic report and fail. Malformed/conflicting usage still fails. Failed checks, mixed
scores, unknown spend or usage above the target can produce a valid report, never a
green quality verdict. No agent, Node outcome test, auth, network, provisioning or paid call is run.
No report admits a next trial, proves enforcement, grants a real gate, edits skills or promotes them.

## Portable retained-baseline demo

`evaluator/synthetic/retained-baseline/` and `later-harness/` are separate self-contained campaigns.
Both name their trial `current`; identity is the pair `(campaignId, trialId)`, not that short name.
All scores, outcome passes, role observations, builds and projection hashes are invented.
Each portable campaign includes `source-coverage.json`, referenced by `sourceCoveragePath`.
It records the exact projection plus contexts (`id`, `role`, operation-selected `required`,
`resources`); each resource records its path, `kind` (`origin`, `canary`, `helper`), SHA256 and
confined citations, plus the observed `marker` for a canary. These invented rows test the reader,
not App loading. Missing/legacy/incompatible coverage is incomplete, never a controlled tie or
improvement. Coverage is descriptive and cannot be supplied as live `CanaryEvidence`.
The [retained-baseline procedure](../../../../docs/operator-guide/model-harness-benchmark.md#replay-an-explicitly-retained-baseline)
copies both directories to a fresh location and invokes:

```powershell
scripts\skalary\Compare-ModelHarnessBenchmark.ps1 -TrialPath "$demo\later-harness\current.json" -BaselineTrialPath "$demo\retained-baseline\current.json" -OutputPath "$demo\later-harness\comparison.md"
```

Expected: a descriptive harness-only sample tie, **inconclusive** overall, one current start,
30 fictional current credits, and historical usage omitted/unknown. Moving both directories together
does not change the comparison or relative report citations. Never merge their ledgers or rewrite
the historical campaign ID. Current starts, including failures/interruptions, retain the three-start
limit. The baseline is one explicitly selected prior trial; no search, checkout or old App is needed.

These records add structured `roles` (per-role request, exercised flag, observed routing), fixed
`grader`, `loadMode` and portable `projection` identity. Main/worker/internal-review policies are
required; absence of optional request fields stays distinct from an explicit setting. Role models,
non-model settings, skill/project source and harness identity are compared separately; grader drift
is incompatible and load-mode/non-model drift is confounded. The historical worker was unexercised;
its policy is declared, not inferred execution. Free-form delegation text is only descriptive.
Legacy single-campaign records above remain usable with an explicit limitation, not as newly
controlled non-regression evidence.

Each root must be disjoint, independently confined and on the same filesystem volume. Computed
absolute report citations across Windows volumes fail before report creation. Absolute record paths, cross-root citations,
missing/linked/secret-bearing evidence, mixed synthetic/live origin and historical account telemetry
fail. Baseline input resolves from the caller location like other explicit paths; its internal
evidence resolves only from its own directory. Nothing writes the historical root.

Future measured snapshots belong under
`tests/evals/results/model-harness-benchmark/<campaign-id>/` only after separate live authorization.
Retain sanitized copies, all quality artifacts and locally resolvable citations, not raw account data.
Set campaign `usage: []`, `usageComplete: false`, `usageOmitted: "private usage omitted"` and every
trial's `usageComplete: false`; remove account observations and regenerate the sanitized report.
Preserve originals and all starts. The command validates omission consistency and screens read files
for high-confidence secrets; the operator still reviews/redacts the entire snapshot before local Git
inclusion. No fake live result, installation, automatic push or account telemetry is retained here.
