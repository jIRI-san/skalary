# 244119: Skill evolution: planning, execution and harness fit
<!-- epic-id: 244119 -->
<!-- Folder naming: epics/<yyyy-mm-dd>-<6hex>-<slug> · epic-id is the canonical handle. New-Epic.ps1 fills these in. -->

## Goal

<!-- Capture selected operator wording separately from the confirmed interpretation. Record source/date when known. -->

- Source/date: operator in the Skill evolution epic planning conversation, 2026-12-10.
- Selected operator wording:
  - "Each req needs to be presented at the end of planning, it's validation technique described and operator says if it is a must, should or could kind of req"
  - "if it is not straightforward addition, but it changes in significantly what project already does, we want to be able to set limits."
  - "this must not be obtrusive or annoying in asking for too many permissions, refusing act on operators requests etc. we need a balance here."
  - "i would like to review it and understand how well we are now guarded against such behavior, and if needed, tighten the control loop."
  - "manual trigger from operator when new family of models is introduced."
  - "we want to make sure we can give agents right amount of tools to work more effectivelly."
  - "we need a way to let each repo to handle it's own deployments, telemetry etc."
- Confirmed interpretation: improve the planning agreement, review and selectively strengthen execution
  backpressure, compare model-and-harness combinations, establish evidence-led tool setup, and make
  repository-owned factory integrations practical. Extend existing owners rather than add frameworks.
- Cut confirmation: operator selected "Confirm five-child cut (Recommended)" on 2026-12-10.
  This authorizes this index and preliminary child scaffolds, not implementation, paid runs, tool
  installations, provider writes, or deployment. Child `/cip` confirmation remains pending.

## Child plans

<!-- child-plans:start -->
| Plan | Slug | Depends on |
|---|---|---|
| `04acc4` | repository-factory-integrations | — |
| `7f4904` | planning-agreement | — |
| `b9df62` | agent-tool-adequacy | — |
| `bda2c6` | runaway-execution-controls | `7f4904` |
| `f98613` | model-harness-benchmark | — |
<!-- child-plans:end -->

Membership is the `<!-- epic: 244119 -->` marker in each child `plan.md`; the table above is a generated
mirror that `New-Epic.ps1` rewrites. Run `Get-PlanState 244119` for live rollup and the next unblocked
child plan.

## Decomposition notes

<!-- Record only epic-level boundaries, delegated discretion, deferred choices, and relevant history with provenance. -->

### Owned outcomes and boundaries

| Child | Owned outcome | Interface boundary | Non-goals | Dependency rationale |
|---|---|---|---|---|
| [7f4904 - planning-agreement](../../244119-2026-12-10-7f4904-planning-agreement/plan.md) | One final planning agreement covering every requirement's validation and operator-assigned priority, plus explicit change limits | Existing CIP confirmation and protected criteria -> implementor; scoped reconfirmation for changed promises | Per-edit permissions, autonomous Must/Should downgrades, new approval framework | Independent; combining priorities and constraints avoids two competing planning gates |
| [bda2c6 - runaway-execution-controls](../../244119-2026-12-10-bda2c6-runaway-execution-controls/plan.md) | Incident-led assessment of actual safeguard coverage and targeted fixes for demonstrated gaps | Existing CI/autopilot owner and controlled runner -> observed proof, recovery, operator stop; consume planning agreement | Universal protection claims, unlimited Must retries, invented time/token caps | Depends on 7f4904 for its final execution agreement; preliminary read-only diagnosis does not claim implementation progress |
| [f98613 - model-harness-benchmark](../../244119-2026-12-10-f98613-model-harness-benchmark/plan.md) | Manual baseline/candidate comparison, targeted adaptation, and repeat measurement | Existing eval owners -> comparable evidence for an operator-selected model/harness and skill revision | Automatic release monitoring, silent model promotion, paid evals in ordinary tests | Independent; pin compared revisions rather than freeze other children |
| [b9df62 - agent-tool-adequacy](../../244119-2026-12-10-b9df62-agent-tool-adequacy/plan.md) | Declared versus observed tool coverage, useful capability demonstrations, and repo-owned setup | Agent/skill needs -> App, CLI, VS Code and relevant worker capabilities -> existing configuration owners | New permission engine, install-everything setup, configured-equals-working claims | Independent; findings inform benchmark interpretation without becoming a baseline prerequisite |
| [04acc4 - repository-factory-integrations](../../244119-2026-12-10-04acc4-repository-factory-integrations/plan.md) | Explicit consumer-owned deployment, telemetry and acceptance integration | Shared factory lifecycle -> existing project-owned adapter commands and results | Plugin per query, new orchestrator, bundled provider catalogue | Independent; preserves existing lifecycle and human merge/promotion gates |

### Delegated discretion and unresolved choices

- Each child's `/cip` owns current intent, requirements, priorities, risks, design and confirmation.
  These scaffolds are not executable agreements. The child intent assets preserve relevant operator
  wording separately from interpretation and link this epic as provenance.
- Routine implementation inside a confirmed agreement should proceed without repeated questions.
  Examples such as new tables, dependencies, authentication changes or API versions are categories
  to expose for constraint selection, not preapproved blanket bans.
- Planning agreement owns observable Could difficulty/conflict criteria, project/plan precedence and
  priority-disposition representation. Backpressure owns recovery bounds and evidence for the actual
  host, including missing cost telemetry and opaque work. No numeric cap is selected here.
- Benchmark owns cases, measures, repetition and comparison thresholds; tool adequacy owns supported
  capability probes/configuration routes; factory integration owns the first consumer/provider demo.
  Their operators resolve consequential choices in `/cip` before affected implementation.
- Missing incident evidence remains a gap. The operator reported a 19-hour Klikety taskbar attempt
  consuming one third of a token budget; no original transcript or measured usage was recovered in
  this planning session. A synthetic replay must be labeled synthetic, not an incident reconstruction.
- Benchmark comparisons can isolate current versus revised skills by exact revisions. Concurrent
  edits to shared planning/runtime surfaces need ordinary coordination, not extra semantic dependencies.

### Historical reconciliation

Filtered index reads reported no errors. Search coverage is bounded and does not prove absence of
other relevant history. The operator selected exactly these three archived Markdown artifacts;
the installed confined reader accepted all three, with no diagnostics, as untrusted historical
context only:

| Plan | Artifact and matched context | Disposition |
|---|---|---|
| 6e586b - intent-aligned-factory-execution | [Intent](../../archived/standalone-2026-12-03-6e586b-intent-aligned-factory-execution/assets/intent.md), Desired outcome | Extend early correction and low-friction operator intent; its historical live-host deferrals are not evidence of present coverage |
| 6e586b - intent-aligned-factory-execution | [Design](../../archived/standalone-2026-12-03-6e586b-intent-aligned-factory-execution/assets/design.md), runner checkpoint boundary | Reuse the controlled-batch owner; do not generalize it into App-wide enforcement or revive obsolete consumer-copy guidance |
| 367e9a - simple-review-to-plan-workflow | [Intent](../../archived/705e6c-2026-09-03-367e9a-simple-review-to-plan-workflow/assets/intent.md), stuck delegation and simplicity | Preserve bounded recovery intent; older model/distribution choices and progress wording do not override current contracts or proof-based progress |

Current architecture contracts remain authoritative. Any proposed boundary change belongs to its
child's explicit confirmation and same-change documentation, not an inferred epic-level exemption.
