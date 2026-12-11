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
task revision, brief, answers, outcome tests and other repository instructions. Native reviews retain
their declared direct bindings; record delegation differences caused by skills rather than claiming
identical internal execution. Do not select a fixed model on behalf of Fusion. Unknown effective
routing stays unknown (REQ-3; DEC-2).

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

## Task fixture and scripted operator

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

The scripted operator supplies fixed answers and fixture-only decision events. Unknown or ambiguous
questions stop the trial; no invented product intent or easiest-answer selection. Real App permission,
repository trust, publication or production CIP gates are not simulated decisions. If the supported
App route cannot distinguish them, qualification fails. Setup and real run authorization remain
human; unattended means no live interview during an admitted trial, not removal of authority.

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
arm, synthetic/live origin, task/skill revisions, setup evidence, plan/diff/test/grade paths, actual
credit sources and completeness. No generalized schema registry or approval receipt. Retain redacted
original evidence beside the report in one explicit local campaign directory.

## Caller-visible interface changes

**Offline report (REQ-3, REQ-4, REQ-5, REQ-7, REQ-8):** operator -> comparison owner -> report/diagnostics.
Rough call: `Compare-ModelHarnessBenchmark.ps1 -TrialPath <local trial records> -OutputPath <report>`.
The owner normalizes bounded local records, checks compatibility/completeness and reports dimension
changes and usage without executing their content.

Success: compatible synthetic records produce a labelled demo with per-trial/cumulative usage and
visible outcome changes. Live records use the same presentation with original evidence and limits.
Failure: malformed/missing evidence or incompatible setup cannot yield a green comparison; return
explicit diagnostics and non-success exit for invalid input. A complete report may describe regression
or inconclusive evidence; successful report creation is not benchmark success.

**App trial (REQ-1, REQ-2, REQ-5, REQ-6):** real operator -> qualified existing App route -> disposable
trial artifacts and attributable usage. Inputs: frozen task/answer card, permitted arm revision,
setup and remaining authorized budget. Success returns generated plan, implementation evidence and
settled spend before the next paid action. Missing isolation, real-approval ambiguity, unsupported High
request, unknown spend or absent credit bound stops without host fallback or weakened criteria.
The procedure hides repeat setup details, not the real human authorization boundary.

## Budget admission and unresolved runtime facts

Maximum three started trials and 10,000 experimental AI credits total. Count root/child/review/grader
calls, failures and between-trial adaptation; deduplicate attribution. After each trial report that
trial's spend, non-trial campaign spend, cumulative total and remaining allowance. Unknown/unsettled
spend is unavailable and blocks the next paid action, not estimated.

Before spending, require supported hard enforcement covering all charged work, or an enforceable
maximum-charge reservation within remaining allowance. Post-paid soft limits, polling, cancellation
after a threshold and day aggregates cannot meet this promise. Build no parallel meter and do not
assume a CLI/SDK sidecar measures App work.

Current evidence establishes a High request interface, not skill isolation, test-only gate simulation,
per-trial accounting or credit enforcement. The exposed usage canvas provides day aggregates without
session IDs and no cap action. Step 1.1 names an actual supported route/evidence or reports a blocker.
No paid probe is permitted to discover whether the cap works.

## Program flow

```mermaid
flowchart TD
    A[Read-only App qualification] --> B{Live prerequisites supported?}
    B -->|No| C[Report blocker; keep paid work pending]
    B -->|Yes| D[Real operator authorizes pilot]
    E[Frozen fixture and rubric] --> F[Offline synthetic comparison demo]
    F --> D
    D --> G[Skill-free trial; report settled spend]
    G --> H[Current-skills trial; report settled spend]
    H --> I{Justified adaptation, authorization and budget?}
    I -->|Yes| J[Adapted-skills trial; report settled spend]
    I -->|No| K[Honest handback; unused slot]
    J --> K
```

Independent offline work may continue after a live-route blocker. No call stack adds useful detail.

## Planning estimates

**Rough implementation effort:** 2-4 working days for fixture, rubric, offline comparison, focused
tests and procedure, assuming existing helpers and native App facilities suffice. Excludes live
qualification waiting time and paid-run duration. Missing App support may block live delivery
indefinitely; it does not authorize platform development. Planning estimate, not measured duration.

**Complexity:** 7/10. Local fixture/report work is small; uncertainty is App-native skill isolation,
test-only approvals and enforceable per-campaign usage. One small pilot cannot establish statistical
confidence or cross-host parity.

## Tradeoffs and non-goals

No automatic promotion, production skill edits, provider writes, scheduled monitoring, new evaluation
platform, binding changes or cross-host adapters. Retain deterministic/premium separation; sibling
work can proceed independently on pinned sources.

The pilot prioritizes skill contribution over the five-trial baseline/new-setup loop. Reporting support
does not claim second-setup live coverage. Same-task adaptation risks overfitting; report it, not a
held-out result. Test-operator coverage and real App enforcement remain explicit stop conditions.
