# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- [Planning and execution canvas design](../../../design-notes/architecture/planning-execution-canvas.design.md)
- [Personal wiki design](../../../design-notes/architecture/personal-wiki.design.md)
- [Direct workflow contract](../../../architecture-notes/arch-direct-workflow.md)
- [Native distribution contract](../../../architecture-notes/arch-install-confinement.md) and
  [publisher guide](../../../design-notes/architecture/plugin-registry.design.md)
- Wiki plan `63ebc1`, Intent / Non-goals: historical context for keeping one selected vault and no
  dependency on an editor or cloud services.
- Copilot SDK `extensions.md`, `agent-author.md` and `MessageOptions`: documented live canvas
  session handle, programmatic send, and queue mode. Not evidence of installed App behavior.

## Live App checks

- Plan docs (1.2): the operator confirmed the compact message (`Selected passage · intent.md`)
  and contextual reply in the disposable Copilot App 1.8.0 session on 2026-12-31. The native
  session loaded Plan docs 1.0.48 package bytes from `01d2755498e4d3c7968cac2edb810eb3ec3661f4`,
  unchanged at `185cf07a12d3b5662976e54f2d9b52ac6daba0d0`. The assistant received and quoted the
  synthetic selection with its full Plan docs file reference. The fixture bytes were unchanged.
- Wiki Overview (2.2): the operator confirmed the compact message (`Selected passage · guide.md`)
  and contextual reply in the same disposable App session after Wiki 0.1.25 was loaded from
  `185cf07a12d3b5662976e54f2d9b52ac6daba0d0`. That version removed the standalone button and kept
  the context menu. Earlier, the assistant observed contextual delivery and unchanged vault bytes
  on Wiki 0.1.24; the 0.1.25 walkthrough result is operator-reported.
- The pending queue card was not verified. The walkthrough used the exact candidate payloads
  through the native SDK in a disposable session, without a global installation.
