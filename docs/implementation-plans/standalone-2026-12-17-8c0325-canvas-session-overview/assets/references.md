# References

- [Current canvas guide](../../../planning-execution-canvas.md) and
  [design note](../../../design-notes/architecture/planning-execution-canvas.design.md):
  native package, confined plan/run reads, read-only refresh and separate runtime observations.
- [559ac3 — planning-and-execution-canvas](../archived/210d10-2026-12-05-559ac3-planning-and-execution-canvas/plan.md)
  intent and decisions, read through the installed CIP context helper as historical context.
  This plan extends live parent visibility but preserves source authority and explicit run selection.
- December 17 local parent-canvas probe, Parent session overview conversation: the actual canvas
  provider called the offered bulk status, session directory and single-session reads through the
  SDK. A fresh loopback page showed two coordinated direct children, one working and one waiting
  for input, then both idle. It excluded unrelated sessions and found App link metadata.
  This bounds feasibility to that host and probe, not nested coverage, navigation or this candidate.
- [Copilot Projects: tracking and steering work](https://docs.github.com/en/copilot/how-tos/github-copilot-app/working-with-projects#tracking-and-steering-work)
  and [Working with canvas extensions](https://docs.github.com/en/copilot/how-tos/github-copilot-app/working-with-canvas-extensions)
  describe the native App surfaces, not a stable public contract for the offered tool shape.
- Focused fixtures: `scripts/skalary/Run-UnitTests.ps1 -TestPath tests/skalary/PlanningExecutionCanvas.Tests.ps1`
  with `-TestName '*test:CanvasSessionOverviewOpen*'`, `'*test:CanvasSessionOverviewScope*'`,
  or `'*test:CanvasSessionOverviewAgentCards*'` for the relevant step. Also select the existing
  `'*test:CanvasActivity samples read-only APIs, reconciles marks and preserves auto-refresh state'`
  case for the retained activity/refresh behavior. These are execution selectors, not results.

## Native App walkthrough

Pending until the exact candidate is observed in step 2.2.
