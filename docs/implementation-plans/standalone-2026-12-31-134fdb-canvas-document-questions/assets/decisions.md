# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 - Ask in the current session (REQ-1, REQ-2).** Use one-off contextual questions and the
  session's non-interrupting queue, not persisted threads, approvals, immediate steering, or a
  second session. A pending question may wait for the session's current work.
- **DEC-2 - Preserve existing reader and workflow ownership (REQ-1, REQ-2).** The planning canvas
  owner keeps plan reads confined to its selected worktree and plan; the wiki owner keeps its
  selected vault and existing note access rules. Use the current private route and provider-owned
  source binding. Limit the user-triggered outbound content to the typed question, displayed
  excerpt and source label. No writes, background context gathering, new transcript store, or
  authority to change confirmed criteria. See the planning canvas, personal wiki and direct workflow
  notes linked in references.
- **DEC-3 - Preserve independent native packages.** Reuse the SDK and each plugin's local mechanisms;
  add no third-party dependency, installation hook, or consumer `.github` copies. As each owner
  changes, use `Sync-PluginScripts.ps1 -ChangedPath` once for its non-script payload and regenerate
  the catalog with `Build-Marketplace.ps1`. Implementation updates the affected design notes and
  user docs. Native distribution remains owned by the App; the plan grants no publication or install
  permission beyond any subsequent explicit approval.
- **DEC-4 - Both readers are required.** The operator assigned Must to REQ-1 and REQ-2. Plan docs
  is the first usable slice, not a substitute for Wiki Overview. No omission or alternate delivery
  route is approved; a changed promise returns to the operator.
