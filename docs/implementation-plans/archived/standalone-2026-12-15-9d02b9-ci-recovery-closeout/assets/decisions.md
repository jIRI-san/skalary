# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 - History closeout, not acceptance (confirmed).**
  Use the existing journal/event infrastructure for one explicit, bounded metadata-only operation.
  A terminal refused outcome closes the ordinary worker attempt; owner-delivered product history
  stays separately described. Do not remove the ordinary resume guard, convert source-only work
  into an accepted slice, create a transferable proof record or return an execution handle.
  A fresh execution campaign remains a separate admission.

- **DEC-2 - Small local source change (confirmed plan bound).**
  Reuse canonical `scripts/skalary/CoordinationJournal.psm1`, existing confinement and append
  validation, current real-Git tests and `scripts/skalary/Sync-PluginScripts.ps1`. No new store,
  event schema, scheduler, agent role, package, receipt, arbitrary repair command or installation.
  Publish source under `plugins/`, never new `.github/skills` or `.github/agents` copies.
  Sources: `docs/design-notes/project/simplicity-first.design.md`,
  `.github/copilot-instructions.md`, and the provisional direct-workflow architecture contract.
  Update affected notes with the operation while preserving the contract that history is not proof.
  A source update is not evidence that an installed consumer loaded it.

- **DEC-3 - Original owner applies the existing-run closeout (confirmed execution bound).**
  The initial usable slice is a tested helper; real catalog history is not a prerequisite for 1.1.
  After accepting and committing 1.1, but before dispatching 1.2, the coordinator performs the
  REQ-4 metadata-only application. It belongs to the original writer, not a slice worker.
  Test both plans' current protected baselines and unchanged catalog scope first; use the exact
  accepted helper source through an admitted source route, not a copied/edited installed module.
  Preserve original run ID `f98613-catalog-20261215` and writer
  `d47beafd-6a00-43fb-ba46-b4a238e70761`.
  A different owner, missing admitted helper source or failed check blocks 1.2 without undoing 1.1.
  This bounds follow-through for a later explicit `/ci` request, not authority to
  mutate the old journal during planning.

- **DEC-4 - Proof and effects remain separate (confirmed plan bound).**
  Keep the original f98613 criteria baseline, accepted 7.1, owner-completed 7.2, six dispositions,
  source-only refusal and review source unchanged. Never reconstruct or rerun that unchanged live
  review to close history. The new fix still needs its own current focused proof and normal
  whole-plan review during implementation. Real permissions, trust, intent changes and publication
  stay human-owned. No live trials, paid calls, old-correction restart, plugin refresh, settings
  change, publication or archive of the benchmark plan.
