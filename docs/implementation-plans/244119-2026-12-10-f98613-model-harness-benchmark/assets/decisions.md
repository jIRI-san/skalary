# Decisions

The epic cut was confirmed on 2026-12-10; child choices below were selected in this child's interview
on 2026-12-11. Exact operator wording and interpretation are retained in intent.md. These decisions
require final confirmation together through the plan header marker; interview selections alone
are neither a planning-confirmed baseline nor paid-run authority.

- **DEC-1 - Outcome and targets.** Initial coverage is CIP and CI. Measure plan quality and working
  implementation, valid-plan adherence and handling defects, not skill formatting or popularity.
  Keep the manual baseline/candidate/adaptation/retest loop inherited from epic 244119.
- **DEC-2 - App Fusion High.** Initial runtime is Copilot App, requested `auto` / `hydrafusion`,
  separate high reasoning/default context as supported by current local App configuration. Record
  requested and observable effective routing separately. Retain native direct review bindings and
  declare delegation differences. No binding changes, silent fallback or App/CLI/VS Code parity claim.
- **DEC-3 - Three arms and the first task.** Operator selected "Include a skill-free control
  (Recommended)" and "Use the task-tracker fixture (Recommended)". Use genuine native skill-free,
  current-skill and adapted-skill arms with one frozen task and setup. The small offline Node
  JSON-import/export task and exact truth in design.md are proposed details for final confirmation.
- **DEC-4 - Scripted test operator.** Operator selected "Script a test operator (Recommended)".
  Preserve interview behavior using fixed scenario answers and fixture-only decision events.
  Unexpected questions stop rather than inventing intent. A real App/human gate is not bypassed by
  a fixture script. Missing supported simulation/isolation blocks that runtime route.
- **DEC-5 - Quality rule.** Operator selected "Use this quality rule (Recommended)". Freeze the
  design.md score anchors and outcome checks before execution, retain score evidence, blind labels
  where practical and expose every dimension. Test failures and regressions cannot be averaged away.
  Single-sample outcomes are descriptive; the overall comparison remains inconclusive.
- **DEC-6 - Pilot budget.** Operator specified at most three trials, spend after each run and no more
  than 10,000 AI credits total; then selected "Three individual trials total (Recommended)".
  Count failed/interrupted started trials, nested/review/grader work and adaptation spend. No automatic
  retry or batch reset. Require attributable settled usage plus supported hard enforcement before
  paid actions; unavailable/soft-only accounting stops. A later changed cap needs explicit approval.
- **DEC-7 - Adaptation and authority.** Use observed evidence to propose one bounded adaptation.
  A real operator selects the change before candidate edits; use a disposable revision, not automatic
  production changes or promotion. Skip the third trial if no justified authorized adaptation exists.
  Normal plan confirmation does not authorize paid trials, installations, publication or deployment.
- **DEC-8 - Ownership and stop conditions.** Reuse existing owners. No new platform, cross-host
  wrapper, global plugin change or speculative shared runner. Read-only qualification precedes live
  work; unsupported App isolation/simulation/accounting/enforcement stops affected work. Independent
  fixture/report work can continue without claiming live completion. Later setup comparisons require
  compatible baseline evidence and separate remaining/new run authority.

## Coordination context

Agent-reported on 2026-12-11 by the Eval migration plan session, not operator approval or proof of
delivered capability: unconfirmed 5bcf79 owns Waza-to-Vally suite/case/grader translation, scoped
runner, provisioning/auth/pins, strict task/trial/grade accounting, Fusion qualification and Waza
retirement. f98613 does not duplicate those changes. Any shared runner/report change needs explicit
ownership agreement before inclusion. Separately reported 0e0f61 owns CIP incomplete-review recovery
guidance, not eval infrastructure; a proposed adaptation touching that behavior requires coordination.

Sibling b9df62 capability findings may inform interpretation but are not a prerequisite. Pin compared
revisions so other epic children continue independently. No epic or sibling artifact is changed here.
