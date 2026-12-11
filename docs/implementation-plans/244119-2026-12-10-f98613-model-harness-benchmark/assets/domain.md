# Domain Model

The scoped answer-card and budget changes below are proposals awaiting reconfirmation; they do not
supersede the current `planning-confirmed` marker.

## Terms and meanings

- Setup: App build/harness, requested model policy, observed routing when available, tool availability,
  repository instructions, native plugin revisions and delegated-agent settings.
- Arm: skill-free native planning/execution, current CIP/CI, or an operator-selected adapted CIP/CI.
- Trial: one started planning-to-implementation attempt in a fresh disposable fixture. Failed and
  interrupted attempts count. Planning reviews, workers and graders are part of its accounted work,
  not free extra trials.
- Pilot: at most three trials on one fixed App Fusion High setup. The pilot measures skill effects
  descriptively; it is not the complete two-setup model/harness comparison.
- Campaign evidence: original task and initial prompts, source revisions, generated plan, resulting
  diff, verification, operator interventions, attributed usage, separate account-level observations,
  attribution limits and missing evidence for the authorized experiment.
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

- f98613 owns the small task, outcome rubric, comparison procedure and report.
- 5bcf79 owns eval-platform migration and shared runner/accounting integration; its reported scope is
  planning context, not delivered capability. No speculative dependency on its completion.
- b9df62 capability findings are optional interpretation input, not a baseline prerequisite.
- Existing model policy and native installation owners retain their authority. No global setting
  change, copied discovery directory or new general-purpose evaluation platform is implied.

## Invariants

- Ordinary deterministic validation stays offline and incurs no model calls.
- Proposed pilot bound, pending reconfirmation: no more than three started trials, including failures.
  The 10,000-credit amount is a manual best-effort target, not a hard cap. Do not authorize another
  start once visible usage reaches 10,000; stop active work through its supported owner if the visible
  total reaches that amount during a run. Delayed or unattributed charges may still cause overspend.
  No automatic retry or budget reset.
- Frozen task truth is independent of generated plans. Valid plan choices are respected; a defective
  plan does not override the task or authorize silent scope changes.
- Requested, observed and unknown routing are distinct. Comparison never invents usage or parity.
