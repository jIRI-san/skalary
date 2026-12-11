# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): Goal, cut and accepted historical-reader provenance.
- [7f4904 - planning-agreement](../../244119-2026-12-10-7f4904-planning-agreement/plan.md): required priority/constraint interface.
- [Autopilot execution](../../../design-notes/architecture/autopilot-execution.design.md): opt-in intent checkpoints, enforcement limits and recovery.
- [Direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): current criteria, host and owner boundaries.
- Source/test touchpoints: `scripts/skalary/Invoke-CiIntentRunner.ps1`,
  `scripts/skalary/CiCoordination.psm1`, `tests/skalary/IntentMonitor.Tests.ps1`,
  `tests/skalary/IntentMonitorRecovery.Tests.ps1`.
- Selected archived historical context only: 6e586b - intent-aligned-factory-execution,
  `assets/intent.md` and `assets/design.md`; 367e9a - simple-review-to-plan-workflow,
  `assets/intent.md`. The epic records exact paths and dispositions. Further history reads use the
  bounded filtered-index/reader protocol, not unrestricted archive scans.
- Original Klikety taskbar session: not located; no transcript/usage citation is available.
