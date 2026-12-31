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

- Plan docs (1.2): partial. On 2026-12-31, the operator reported success with the compact message
  in Copilot App 1.8.0. In the native dev canvas (Plan docs 1.0.47 source at
  `3cb02f0924423acfde5665f81740fdde911d2b6a`), the owning conversation received the request and
  returned the selected passage with the correct file reference available to the assistant.
  This used the active plan and worktree provider, not the prescribed disposable fixture with
  the candidate package. The pending queue card was not checked.
- Wiki Overview (2.2): pending.
