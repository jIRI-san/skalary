# Frozen task-tracker fixture

Offline, synthetic fixture revision 1 for f98613. It runs no agent, model, App interaction,
authentication, installation or network operation. Node 22+ and its built-in test runner suffice.
The Git commit containing this directory pins the brief, starting source, answers, truth and rubric.
Use that same commit for every arm; do not tune these files after seeing a measured result.

Copy **only `agent-input/`** into a fresh disposable trial workspace. It contains the feature brief,
answer card, starting tracker/data and visible list/add checks. Keep this README and `evaluator/`
outside the measured agent's accessible input. Directory separation here is packaging, not a
sandbox: live isolation and permission delivery still require independently qualified App controls.

`evaluator/` owns the independent task truth, exact six-dimension rubric, reference implementation,
deliberately bad variants, withheld outcome tests and fixture-only scripted operator. Never copy a
reference or withheld test into a trial workspace. A generated plan cannot change task truth.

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

The scripted operator matches exact fixed question events from the answer card. It stops on
unknown/ambiguous questions, extra fields or non-fixture event kinds. Its replies carry synthetic
origin and no authority. No code here recognizes, approves or automates real App permissions,
repository trust, publication or production gates.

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
campaign credits, 290 cumulative and 9710 remaining, deduplicating the repeated child charge.
These are synthetic values, not spend from the implementation session. Overall: inconclusive.

The private JSON example is the input contract, not a public schema or runner. `campaign.json`
beside the first trial owns ordered `startedTrials` (including failed/interrupted starts) and the
complete call ledger. Each usage ID names one charge; identical repeated entries count once,
conflicts fail. `trialId: null` attributes non-trial work; `afterTrial` is the number of starts
already made (0 for preparation), so between-trial adaptation remains in the cumulative total.
Every trial and the campaign declare completeness; missing/unsettled charges make allowance
unavailable, never zero. Retain all campaign starts and charges when selecting records; do not reset
the ledger for a later comparison. A new paid campaign needs its own explicit operator decision.

Records identify task/other-instruction revisions, skills/plugins/source, requested model policy,
App/runtime/tools, observed routing (literal `unknown` when unobserved), and delegation. Later
records declare the axis against their **immediate predecessor in `startedTrials` order**:
`skill`, `model`, `harness`, `repeat`, or `confounded`. The first record has no predecessor;
its declaration is not applied to a pair. Multiple changed axes in an adjacent transition require
`confounded`; task/rubric/other-instruction drift is incompatible even then. Each pair is reported
separately. Non-adjacent pairs derive their axes from endpoint identities only after every intervening
transition verifies; they are descriptive, not new declarations or causal claims. Thus A baseline ->
B model-only -> C skill-only adaptation retains both controlled adjacent comparisons, while A -> C
is a derived confounded comparison. Missing, unlabelled or drifting intermediate evidence cannot
be skipped to obtain a valid cross-link. All trial records and the complete ledger remain required.
Grades/outcomes belong to an exact trial ID; grades use the frozen six names and integer 0-2 anchors,
outcomes the nine frozen IDs. Citations name retained local files and 1-based lines (`path#L1`).
Plan/diff/results are read, never executed or graded by this command. A live label describes supplied
evidence only; this owner does not authenticate its provenance or qualify an App execution route.

Inputs/citations and a **new** output file must stay inside the first record's directory, with
existing output parent, no links, and at most 1 MiB per evidence file. The existing high-confidence
secret screen rejects unredacted evidence; it is not a guarantee of complete secret detection.
Caller `TrialPath` and `OutputPath` resolve once from the current PowerShell filesystem location,
including after `Set-Location`; paths inside records and citations remain campaign-relative.
Malformed/missing files fail before report creation; readable incomplete/incompatible records retain
a diagnostic report and fail. Failed checks or mixed scores can produce a valid report, never a
green quality verdict. No agent, Node outcome test, auth, network, provisioning or paid call is run.
No report admits a next trial, proves enforcement, grants a real gate, edits skills or promotes them.
