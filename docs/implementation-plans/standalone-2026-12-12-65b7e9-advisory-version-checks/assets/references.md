# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- scripts/skalary/CoordinationJournal.psm1: collection, journal open and read.
- plugins/autopilot/scripts/NativePluginSource.psm1: source selection and launcher comparison.
- plugins/continue-implementation/skills/ci/SKILL.md and assets/app-coordinator.md: admission.
- tests/skalary/CiCoordination.Tests.ps1, NativePluginAdmission.Tests.ps1,
  AppCiRuntime.Tests.ps1: existing fixtures.
- scripts/skalary/Sync-PluginScripts.ps1: synchronization, not runtime admission.
- docs/design-notes/project/simplicity-first.design.md.
- docs/design-notes/architecture/plan-workflow.design.md, autopilot-execution.design.md,
  unattended.design.md, plugin-registry.design.md.
- docs/architecture-notes/.architecture-notes.md and arch-direct-workflow.md; read relevant
  full contract before implementation. No locked-contract waiver.
- Loaded native CIP decision/review protocols and model aliases.
