# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [244119 - skill-evolution](../../epics/2026-12-10-244119-skill-evolution/epic.md): clarified repository-owned integration intent.
- [Factory loop](../../../design-notes/architecture/factory-loop.design.md): setup, project commands, live pre-merge and simulated deployment scope.
- [Factory contract](../../../architecture-notes/arch-factory-loop.md): explicit consumer root, operation identity, recovery and human gates.
- [Native distribution contract](../../../architecture-notes/arch-install-confinement.md): consumer setup is separate from plugin enabling.
- Likely touchpoints: `plugins/factory-loop/skills/factory-loop/scripts/Setup-FactoryLoop.ps1`,
  existing factory adapter/operator guidance and `tests/factory-loop/`.
- Consumer repository, provider and live demonstration target: not yet selected; `/cip` owns selection.
