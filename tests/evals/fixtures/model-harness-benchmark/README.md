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
from subjective rubric grades. Missing grades are unavailable, not zero; no grade/report engine
or model-quality claim is supplied by this fixture.

The scripted operator matches exact fixed question events from the answer card. It stops on
unknown/ambiguous questions, extra fields or non-fixture event kinds. Its replies carry synthetic
origin and no authority. No code here recognizes, approves or automates real App permissions,
repository trust, publication or production gates.
