# Domain Model

The model-upgrade, scoped-routing and repository-retention changes were confirmed together.
The existing task/rubric and upfront-answer agreements remain confirmed. The proposed account-total
soft target is a pending scoped replacement for DEC-6.

## Terms and meanings

- Setup: App build/harness, requested model policy, observed routing when available, tool availability,
  repository instructions, native plugin revisions and delegated-agent settings.
- Arm: unchanged benchmark-enabled CIP/CI on Sol 6.1, the same revision on Sol 6.2, or a
  regression-led operator-selected adaptation on Sol 6.2.
- Trial: one started planning-to-implementation attempt in a fresh disposable fixture. Failed and
  interrupted attempts count. Planning reviews, workers and graders are part of its accounted work,
  not free extra trials.
- Pilot: at most three new trials on one fixed native App harness, with the selected model changed
  across main/delegated/internal-review roles. Separate benchmark grading remains fixed.
- Harness comparison: later authorized execution on a new harness against a repository-retained
  result with the same model/skill/task/grading. The old harness need not be runnable.
- Benchmark model context: explicit run-scoped override owned by existing native dispatch, not a
  global default, fixture instruction or new authority store. Omission preserves normal routing.
- Campaign evidence: original task and initial prompts, source revisions, generated plan, resulting
  diff, verification, operator interventions, attributed usage, separate account-level observations,
  attribution limits and missing evidence for the authorized experiment.
- Retained baseline: sanitized self-contained repository snapshot with original campaign/trial
  identity, revision/configuration evidence, plans/diffs, outcomes and grades. Historical evidence
  is not a new start and does not add historical spend to a new campaign.
- Synthetic replay: offline canned inputs for checking fixture/report logic. Not a real App trial,
  model score, cost estimate or qualification.

## Actors and boundaries

- Real operator selects setups, authorizes paid work, chooses adaptations and controls real human gates.
- The proposed measured arms receive the same frozen scenario facts in their initial prompts. The
  offline answer matcher remains a fixture utility, not a live answer channel. The real operator
  handles uncovered questions and gates; no fixture can grant project permission.
- App runs the measured work. A result from CLI, SDK, Waza or Vally alone is not App qualification.
- The report owner compares evidence and labels gaps; it neither runs agents nor promotes a model/skill.

## Interfaces and ownership

- f98613 owns the small task, outcome rubric, private comparison/retention procedure and the selected
  benchmark-only model override through existing native routing owners.
- Historically, 5bcf79 proposed eval-platform migration and shared runner/accounting integration; it
  was archived as abandoned. No current owner or dependency is inferred. Shared changes remain out
  of scope without an explicit current ownership agreement.
- b9df62 capability findings are optional interpretation input, not a baseline prerequisite.
- Existing model policy and native installation owners retain their authority. Defaults stay
  unchanged; the benchmark exception updates affected dispatch contracts without bypassing source
  admission. No global setting change, copied discovery directory or new evaluation platform.

## Invariants

- Ordinary deterministic validation stays offline and incurs no model calls.
- Retained pilot bound: no more than three started trials, including failures.
  Proposed budget revision, pending scoped confirmation: use the existing AI Credits Breakdown to
  observe a soft account-total threshold of 237,226.492 credits over the UTC range beginning
  2026-12-01, based on the 227,226.492-credit snapshot at 2026-12-13T18:11:23.337Z plus 10,000.
  If visible usage reaches that threshold, do not start again and stop active work. If the view is
  unavailable, mark unknown and ignore this soft target; add no skill changes, tracking/control
  machinery or budget-only blocker. Delayed/unattributed charges may exceed it. No automatic retry
  or budget reset.
- Frozen task truth is independent of generated plans. Valid plan choices are respected; a defective
  plan does not override the task or authorize silent scope changes.
- Requested, observed and unknown routing are distinct. Comparison never invents usage or parity.
