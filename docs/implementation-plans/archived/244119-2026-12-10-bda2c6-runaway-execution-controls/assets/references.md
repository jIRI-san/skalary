# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): Goal, cut and accepted historical-reader provenance.
- [7f4904 - planning-agreement](../../archived/244119-2026-12-10-7f4904-planning-agreement/plan.md): required priority/constraint interface and delivered consumer implementation.
- [Autopilot execution](../../../design-notes/architecture/autopilot-execution.design.md): opt-in intent checkpoints, enforcement limits and recovery.
- [Direct workflow contract](../../../architecture-notes/arch-direct-workflow.md): current criteria, host and owner boundaries.
- Source/test touchpoints: `scripts/skalary/Invoke-CiIntentRunner.ps1`,
  `scripts/skalary/CiCoordination.psm1`, `scripts/skalary/Test-AppCiWorkerResult.ps1`,
  `plugins/continue-implementation/skills/ci/assets/app-coordinator.md`,
  `plugins/continue-implementation/skills/ci/assets/container-coordinator.md`,
  `tests/skalary/IntentMonitor.Tests.ps1`, `tests/skalary/IntentMonitorRecovery.Tests.ps1`,
  `tests/skalary/AppCi.Tests.ps1`, `tests/skalary/AppCiRuntime.Tests.ps1`,
  `tests/skalary/CiContainer.Tests.ps1`, `tests/skalary/CiContainerTransport.Tests.ps1`.
- Coverage distinction: repository source, static tests and disposable local fixtures establish
  implementation/test behavior only. They do not establish live Copilot App worker interruption,
  continuous in-flight observation, or effective runtime qualification.
- Container-owner detail: the existing whole-container guide allows the intent runner only for
  explicitly routed commands through its existing owner journal. This does not control every native
  delegate action or qualify live Podman behavior.
- Selected archived historical context only: 6e586b - intent-aligned-factory-execution,
  `assets/intent.md` and `assets/design.md`; 367e9a - simple-review-to-plan-workflow,
  `assets/intent.md`. The epic records exact paths and dispositions. Further history reads use the
  bounded filtered-index/reader protocol, not unrestricted archive scans.
- Original Klikety taskbar session: not located; no transcript/usage citation is available.
