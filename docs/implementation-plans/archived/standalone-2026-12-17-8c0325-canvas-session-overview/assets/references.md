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

Native App walkthrough passed on 2026-12-17 in local Windows Copilot App `1.8.0`, using the native
`planning-execution-canvas` package `1.0.29`. The installed manifest and all 18 declared payload
files matched publisher revision `e8dd44641af72122e3a7f5553617ec77368b750f` byte for byte.

- The operator selected **Passed all checks** for the installed App walkthrough: the canvas
  opened before plan selection; the nested probe appeared under its coordinator with **Needs
  input**, without question text or unrelated sessions; clearing the prompt and refreshing
  removed the badge.
- The operator checked the runtime-agent summary and its on-demand details at normal and
  narrow panel widths after choosing `8c0325 — canvas-session-overview` without a recorded run,
  and opened the **Plan** document tile.
- The parent independently observed the nested probe move from waiting for input to idle.
  All three disposable worktrees remained clean at the candidate revision, and the owner
  worktree was clean before recording this evidence.

This walkthrough covers the local installed App only. It does not qualify workflow-triggered
auto-open, live recorded-run journal handling, or other hosts.
