# Decisions

The epic cut was confirmed on 2026-12-10; child choices below were selected in this child's interview
on 2026-12-11. Exact operator wording and interpretation are retained in intent.md. The initial plan
choices and later scoped replacements were confirmed in the plan revision committed as
`d46fe06c193cb80d74f5490592b56bc5692811ec`; this edit reconciles historical status wording.
Interview selections alone were not a planning-confirmed baseline or paid-run authority.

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
  JSON-import/export task and exact truth in design.md were confirmed in the planning baseline.
- **DEC-4 - Scenario-answer delivery (confirmed scoped replacement).** The
  earlier selection was "Script a test operator (Recommended)". The operator later requested:
  "Give all scenario answers in the initial prompt". Confirmed replacement: include the complete same
  frozen answer card in each arm's initial prompt; do not inject answers later through an App action.
  This measures planning with scenario facts supplied, not interactive CIP interviewing. The
  fixture-only answer matcher remains an offline test utility, not the live answer channel. An
  uncovered question pauses for the human operator or stops; no real App gate is simulated. This
  replacement was confirmed in the scoped plan revision committed as
  `d46fe06c193cb80d74f5490592b56bc5692811ec`; it changes no live human gate or paid-run authority.
- **DEC-5 - Quality rule.** Operator selected "Use this quality rule (Recommended)". Freeze the
  design.md score anchors and outcome checks before execution, retain score evidence, blind labels
  where practical and expose every dimension. Test failures and regressions cannot be averaged away.
  Single-sample outcomes are descriptive; the overall comparison remains inconclusive.
- **DEC-6 - Pilot budget (confirmed scoped replacement).** The operator's
  confirmed budget was at most three individual starts and 10,000 AI credits. The operator later
  selected "Replace it with manual best-effort monitoring". Confirmed replacement: retain the 10,000
  figure as a manually observed target, not a guaranteed cap. The operator observes available
  account usage and does not authorize another start once the visible total reaches 10,000; they may
  stop sooner. If observed usage reaches 10,000 during a run, the operator stops active work through
  its supported owner. Exact trial attribution and hard enforcement are not prerequisites.
  Delayed/unattributed charges can be missed and spend may exceed the target. Report observed values
  only and mark unknowns; no automatic retry or reset. The three-start limit and separate real
  authorization remain unchanged. This replacement was confirmed in the scoped plan revision
  committed as `d46fe06c193cb80d74f5490592b56bc5692811ec`; it authorizes no paid run.
- **DEC-7 - Adaptation and authority.** Use observed evidence to propose one bounded adaptation.
  A real operator selects the change before candidate edits; use a disposable revision, not automatic
  production changes or promotion. Skip the third trial if no justified authorized adaptation exists.
  Normal plan confirmation does not authorize paid trials, installations, publication or deployment.
- **DEC-8 - Ownership and stop conditions.** Reuse existing owners. No new platform, cross-host
  wrapper, global plugin change or speculative shared runner. Per-arm skill isolation and disposable
  write containment remain live prerequisites. Upfront scenario answers replace simulated live
  answer delivery; real gates remain human. Manual account-usage observation replaces exact
  attribution/hard-cap enforcement as the proposed budget method, with overspend risk explicit.
  Independent fixture/report work can continue without claiming live completion. Later setup
  comparisons require compatible baseline evidence and separate remaining/new run authority.

## Coordination context

Agent-reported on 2026-12-11 by the Eval migration plan session, not operator approval or proof of
delivered capability: unconfirmed 5bcf79 owns Waza-to-Vally suite/case/grader translation, scoped
runner, provisioning/auth/pins, strict task/trial/grade accounting, Fusion qualification and Waza
retirement. f98613 does not duplicate those changes. Any shared runner/report change needs explicit
ownership agreement before inclusion. Separately reported 0e0f61 owns CIP incomplete-review recovery
guidance, not eval infrastructure; a proposed adaptation touching that behavior requires coordination.

Sibling b9df62 capability findings may inform interpretation but are not a prerequisite. Pin compared
revisions so other epic children continue independently. No epic or sibling artifact is changed here.
