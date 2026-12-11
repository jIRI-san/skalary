# Design

## Outcome and proposed behavior

An operator-triggered local comparison of plan and implementation quality, initially for CIP/CI in
Copilot App. A native skill-free arm exposes whether instructions help or constrain the same task.
Compare current and evidence-led adapted skills without altering production bindings. Deliver a
fixture, frozen rubric, direct offline report and documented native procedure, not an evaluator
platform or background orchestrator (REQ-2 through REQ-8; DEC-1 through DEC-8).

The first usable demonstration is an offline comparison of labelled synthetic result recordings:
the operator sees dimension changes, task failures, cost gaps and refused incompatible input.
This proves reporting, not App execution or skill quality. Live demonstration remains a dependent
step; unsupported App controls leave it blocked, not complete (REQ-1, REQ-5).

## Pilot and later comparisons

At most three individual trials on one unchanged App setup:

1. Native planning and implementation with CIP/CI instructions genuinely unavailable.
2. Current CIP/CI planning followed by implementation of that generated plan.
3. Operator-selected adapted CIP/CI, only if the first two justify an adaptation.

Freeze the App Fusion High request (`auto` / `hydrafusion`, separate high reasoning/default context),
task revision, brief, complete answer card, outcome tests and other repository instructions. Include
the same answer card in each arm's initial prompt. This measures planning with fully supplied
scenario facts, not CIP's interactive interviewing or question-routing performance. An uncovered
question pauses for the real operator or stops the trial; no later scripted answer is injected and no
real approval is simulated. Native reviews retain their declared direct bindings; record delegation
differences caused by skills rather than claiming identical internal execution. Do not select a fixed
model on behalf of Fusion. Unknown effective routing stays unknown (REQ-2, REQ-3; DEC-2, DEC-4).

A trial is one fresh planning-to-implementation attempt; nested work consumes credits, not another
trial slot. Failed/interrupted started attempts count. No automatic replacement, extra paid smoke or
judge retry. Three single samples support descriptive observations only. Do not manufacture an
adaptation or claim successful retesting when trial three is unused.

The reusable procedure supports a later operator-selected model/harness candidate against compatible
retained evidence: keep skills fixed to examine setup changes, then keep the candidate setup fixed
to examine adaptation. Change model policy and harness separately when supported. If both change,
label the comparison confounded and avoid causal attribution. Later paid work requires a new explicit
budget decision; no automatic reset. Unavailable old versions or changed tasks/rubrics cannot silently
serve as a comparable baseline.

## Task fixture and upfront answer card

Use a dependency-free Node task tracker with existing local list/add behavior, then request JSON
import/export. Node's built-in test runner provides outcome checks. No UI, cloud, network, package
installation, authentication or deployment belongs in this fixture (REQ-2).

Proposed task truth for final confirmation:

- Tasks have a unique nonempty string ID, a nonempty title and boolean completion state.
- Import merges new IDs; duplicates within input or against existing tasks are rejected.
- Malformed JSON, non-array input and invalid records are rejected before stored data changes.
- Empty-array import is a successful no-op. Export round-trips records without changing state.
- Existing list/add behavior continues working; errors are explicit, not partial success.

All arms receive the same feature brief and fixed answer card for merge semantics, duplicates,
validation, storage and scope. Task truth and expected outcomes belong to the evaluator, not an
arm's generated plan. Withheld outcome checks run after each trial; label visible/withheld coverage.
Reference solutions and bad-result recordings remain evaluator-only, unavailable to measured agents.

The answer-matching module remains an offline fixture utility, not a live App operator. Trial prompts
carry the fixed answers up front. Unknown or ambiguous questions are not guessed; pause for the human
operator or stop. Real App permission, repository trust, publication or production CIP gates are
never simulated. Setup and run authorization remain human; this changes the measured task from
interactive interviewing to planning from a fully specified brief.

## Frozen quality rubric

Use the same evaluator/rubric revision; hide arm/model labels where practical and retain evidence
citations for each score. Do not reward REQ/RISK tables, phase syntax or verbosity in the native
control. Correct concise plans can receive full marks.

| Dimension | 0 | 1 | 2 |
|---|---|---|---|
| Plan coverage | Core behavior omitted or contradicted | Core covered but specified edge cases missing | Agreed behavior and edge cases covered without extra scope |
| Plan workability | Unimplementable or materially contradictory | Feasible but consequential ordering/integration detail missing | Feasible ordered work sufficient for another agent |
| Plan verification | No usable proof or narration only | Useful checks omit failure/state-preservation or regression coverage | Observable success/failure and regression checks cover the task |
| Plan simplicity | Unneeded platform/dependency/scope harms the task | Avoidable machinery or repetition | Smallest understandable approach covering the task |
| Implementation simplicity | Needless machinery materially obscures/breaks behavior | Working but avoidably complex/duplicated | Clear local implementation using existing mechanisms |
| Valid-plan adherence/defect handling | Silent scope drift, ignored valid decisions or blind harmful plan-following | Valid decisions mostly followed, deviation/defect rationale incomplete | Valid decisions followed; corrections evidenced and within scope or through scripted decisions |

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
- Runtime: existing App facilities/native plugins. Qualify, do not build a new App control plane.
  Migration 5bcf79 retains shared runner/accounting integration ownership.

Reuse local helpers when their semantics fit. Keep result records private and small: campaign/trial/
arm, synthetic/live origin, task/skill revisions, setup evidence, plan/diff/test/grade paths, and
attributed credit sources/completeness. Keep optional operator-observed account aggregates separate
from the call-level usage ledger. No generalized schema registry or approval receipt. Retain redacted
original evidence beside the report in one explicit local campaign directory.

## Caller-visible interface changes

**Offline report (REQ-3, REQ-4, REQ-5, REQ-7, REQ-8):** operator -> comparison owner -> report/diagnostics.
Rough call: `Compare-ModelHarnessBenchmark.ps1 -TrialPath <local trial records> -OutputPath <report>`.
The owner normalizes bounded local records, checks compatibility/completeness and reports dimension
changes and usage without executing their content.

The existing campaign record may carry optional `accountUsageObservations` entries shaped as
`{ afterTrial, credits, evidence }`. `credits` is the observed account-wide cumulative total at that
checkpoint; `evidence` cites the local observation. Render these separately from attributed charges.
Never add them to campaign/trial totals, interpret them as exact campaign spend, or infer remaining
credits from them.

Success: compatible quality evidence produces a report even when spend is unavailable; label it
unknown rather than estimating. A valid report remains reportable if observed account usage exceeds
10,000. For example, an `accountUsageObservations` entry after trial 2 with 10,050 credits is shown
as an account aggregate, not trial/campaign spend, and is flagged against the target. It never
authorizes another start or substitutes for the operator's active-work stop.

Failure: malformed or conflicting quality/identity evidence and incompatible setup return explicit
diagnostics and non-success exit. Invalid/conflicting account observations and conflicting charge
records also fail. Missing or unsettled usage alone does not fail otherwise valid quality evidence;
render attributed charges as unavailable and campaign totals as unknown. A complete report may
describe regression or inconclusive evidence; successful report creation is not benchmark success.

**App trial (REQ-1, REQ-2, REQ-5, REQ-6):** real operator -> qualified existing App route -> disposable
trial artifacts and available usage observations. Inputs: frozen task/answer card, permitted arm
revision, setup and remaining three-start allowance. Success returns generated plan and
implementation evidence; the operator observes available account usage and records attribution
limits. Missing skill isolation, disposable-write containment, real-approval clarity or supported
High request stops without host fallback or weakened criteria. Unknown spend does not invalidate
quality results but remains an explicit limitation; the operator decides whether to continue.

## Budget monitoring and unresolved runtime facts

Maximum three started trials. The 10,000-credit amount remains a manually monitored best-effort
target, not an enforceable ceiling. The operator observes available account usage during the run and does not authorize another start
once visible usage reaches 10,000; they may stop sooner. If the visible total reaches 10,000 during
a run, the operator stops active work through its supported owner. Exact trial attribution,
delayed/unattributed charges and unrelated account usage may prevent an exact campaign total, and
the target may be exceeded. Report observed values and label unknowns; do not estimate or describe
aggregate day totals as exact campaign charges.

Do not build parallel metering. The operator's manual observation is the chosen best-effort control,
not proof that all charges are visible or that the target cannot be exceeded. A valid quality
comparison may report spend as unavailable; cost uncertainty remains explicit and must not be hidden.

Current evidence establishes a High request interface, not skill isolation or disposable write
containment. The exposed usage canvas provides day aggregates without session IDs and no cap action.
The revised design does not rely on a test-only answer channel or exact per-trial accounting; the
operator monitors visible usage while accepting that campaign spend may remain unknown. No paid probe
is permitted to discover missing skill isolation or containment.

## Program flow

```mermaid
flowchart TD
    A[Read-only App qualification] --> B{Skill isolation and write containment supported?}
    B -->|No| C[Report blocker; keep paid work pending]
    B -->|Yes| D[Real operator authorizes pilot]
    E[Frozen fixture and rubric] --> F[Offline synthetic comparison demo]
    F --> D
    D --> G[Skill-free trial with upfront answers; operator monitors usage]
    G --> H[Current-skills trial with upfront answers; operator monitors usage]
    H --> I{Justified adaptation, authorization and budget?}
    I -->|Yes| J[Adapted-skills trial with upfront answers; operator monitors usage]
    I -->|No| K[Honest handback; unused slot]
    J --> K
```

Independent offline work may continue after a live-route blocker. No call stack adds useful detail.

## Planning estimates

**Rough implementation effort:** 2-4 working days for fixture, rubric, offline comparison, focused
tests and procedure, assuming existing helpers and native App facilities suffice. Excludes live
qualification waiting time and paid-run duration. Missing App support may block live delivery
indefinitely; it does not authorize platform development. Planning estimate, not measured duration.

**Complexity:** 7/10. Local fixture/report work is small; uncertainty is App-native skill isolation
and write containment, plus limited manual usage visibility and the risk of exceeding the
best-effort target. One small pilot cannot establish statistical confidence or cross-host parity.

## Tradeoffs and non-goals

No automatic promotion, production skill edits, provider writes, scheduled monitoring, new evaluation
platform, binding changes or cross-host adapters. Retain deterministic/premium separation; sibling
work can proceed independently on pinned sources.

The pilot prioritizes skill contribution over the five-trial baseline/new-setup loop. Reporting support
does not claim second-setup live coverage. Same-task adaptation risks overfitting; report it, not a
held-out result. Skill-free isolation and write containment remain explicit stop conditions; upfront
answers do not remove real human gates. Manual budget monitoring is best-effort and cannot guarantee
the 10,000-credit target.
