# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 - Ask in the current session (REQ-1, REQ-2).** Use one-off questions or action requests and the
  session's non-interrupting queue, not persisted threads, approvals, immediate steering, or a
  second session. A pending message may wait for the session's current work. Keep the existing
  Ask Copilot action, composer, quote/source preview, explicit Send and Ctrl+Enter. Show the typed
  message followed by `Selected passage · <filename>` in chat. No native attachment chip or composer
  handoff is needed.
- **DEC-2 - Preserve existing reader and workflow ownership (REQ-1, REQ-2).** The planning canvas
  owner keeps plan reads confined to its selected worktree and plan; the wiki owner keeps its
  selected vault and existing note access rules. Use the current private route and provider-owned
  source binding. The display filename comes from that binding. Limit the model-facing content
  to the typed request and reference data containing the displayed excerpt and full provider
  source. No background context gathering, new transcript store, canvas-side writes or authority
  to change confirmed criteria. Copilot handles requested actions under normal session permissions.
  See the planning canvas, personal wiki and direct workflow notes linked in references.
- **DEC-3 - Preserve independent native packages.** Reuse the SDK and each plugin's local mechanisms;
  add no third-party dependency, installation hook, or consumer `.github` copies. As each owner
  changes, use `Sync-PluginScripts.ps1 -ChangedPath` once for its non-script payload and regenerate
  the catalog with `Build-Marketplace.ps1`. Implementation updates the affected design notes and
  user docs. Native distribution remains owned by the App; the plan grants no publication or install
  permission beyond any subsequent explicit approval.
- **DEC-4 - Both readers are required.** The operator assigned Must to REQ-1 and REQ-2. Plan docs
  is the first usable slice, not a substitute for Wiki Overview. No omission or alternate delivery
  route is approved; a changed promise returns to the operator.
