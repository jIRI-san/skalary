---
description: Read when changing the native planning and execution canvas, its owner adapters, or its refresh and lifecycle fixtures.
globs:
  - plugins/planning-execution-canvas/**
  - scripts/skalary/{Read-PlanningCanvas.ps1,Read-CanvasExecution.ps1,Test-PlanningCanvas.mjs}
  - tests/skalary/PlanningExecutionCanvas.Tests.ps1
  - docs/planning-execution-canvas.md
---

# Planning and execution canvas

## Architecture

| Input | Read boundary |
|---|---|
| Omitted, null or empty Open input | Resolve the runtime working directory to its current Git worktree, then list only its normal active/archived plan inventory. Require explicit ID-and-slug selection even for one candidate. No alternate locations or file picker. |
| Explicit repository root and canonical plan ID | `Read-PlanningCanvas.ps1` resolves the selected plan and confined assets. `Get-PlanState -Json` and `Get-PlanMetadata` provide structure; `Test-PlanCriteriaBaseline` alone verifies protected criteria. RFC, diagrams and Capture remain contextual. |
| Optional known run via `show_execution` | `Read-CanvasExecution.ps1` checks plan, criteria, run, writer, repository roots and source commit. Ordinary runs use the owner's existing read-only result; issue runs use the explicit recorded `Get-CiIssueHandback` path. A plan alone maps to no run. |
| Optional matched observations | Worker activity and pending-input status require an exact assignment and source match. Podman status requires the exact run, engine, connection and container, not the image or an attempt. Observations never supply acceptance. Recovered acceptance and recorded blockers remain history. |

## Design decisions

- The native provider holds one transient selection and snapshot per open panel. A focus reads the
  cached loopback page; **Refresh** posts only to its private route, without a body or selectors.
  The provider reuses the bounded readers for that selection. A fixed CSP-hashed script replaces the
  read-only snapshot, not the panel. No host bridge, run discovery, subscription, push or state store.
- The reader preflights the corpus, archive directory, candidate directories and regular plan files
  with existing confinement helpers before the normal inventory reader consumes metadata, including
  direct root-and-ID opens. Enumeration errors stop the read rather than becoming an empty list.
  Inventory returns identities only. Selection posts a canonical ID to the private route; the
  provider rechecks unique membership and the confined plan-file digest before reading assets.
  Missing, empty, unsafe, inaccessible and stale selection states remain explicit.
- Manual refresh rechecks selected disk sources and bindings. It does not reread an ordinary journal
  independently or re-observe transferred activity; earlier ordinary acceptance becomes historical.
  A failed plan read retains only labeled stale plan content, without the prior execution projection.
  A failed run read leaves that section explicitly unavailable, missing, stale or inaccessible.
- Closing the panel retires its route. Bare-open panels allow another explicit inventory choice;
  that choice clears previous plan and execution data before reading, even on failure. Explicit
  root-and-ID panels need a fresh open to switch. A different root always needs a fresh open.
  `show_execution` replaces the selected run before reading it; a superseded request cannot restore
  the old run. Rehydrate reads the open input again and cannot restore transfers. Provider
  availability does not establish source freshness.
- Bare-open rehydrate returns to the selector; it does not persist the in-panel choice or owner run.
  Incomplete explicit input is rejected rather than silently entering discovery.
- The compact picker button opens a searchable dropdown with a bounded, scrolling list.
  Search matches ID or name, ignoring case and surrounding whitespace. The picker defaults to
  Active, with Archived and All filters applied to the existing inventory.
  Filtering does not read or select a plan. Successful selection collapses the picker under
  **Change plan** and focuses the loaded plan heading; refresh keeps it collapsed and retains
  the filter and search. Failed selection leaves the picker and error visible. This prevents a long inventory
  from hiding the successfully loaded plan below the fold.
- The overview groups clickable document tiles for the plan, intent, domain, decisions, requirements,
  risks, RFC, references and captured follow-ups. Return references and execution are separate tiles.
  A click opens one read-only document in a side pane inside the canvas; narrow panels place it above
  the overview. Heading-based contents links navigate within that document. Closing restores focus to
  its tile; refresh retains the document choice, while switching plans clears it.
  Phase totals and completed counts come from owner-parsed `PhaseSteps`; empty phases are not complete.
  Step totals use owner checklist progress. Per-phase lists preserve pending/in-progress/done marks.
  These are structural counts, never execution acceptance. File metadata is collapsed separately.
  Artifact Markdown renders headings, lists, tables, quotes, disabled checkboxes and code with a
  vendored MIT Marked 15.0.12 parser (`marked@15.0.12`, `lib/marked.esm.js` plus `LICENSE.md`).
  No runtime package installation or CDN is needed. HTML comments are hidden; bare details/summary
  contract wrappers render as generated disclosures with escaped summary text. Other raw HTML is
  escaped; artifact links and images render as text without URLs. Diagrams remain code.
  Only generated TOC fragment links navigate, with document-scoped IDs.
  Generated plan labels pair ID and slug; machine IDs stay unchanged.
  The PowerShell reader escapes non-ASCII characters in JSON so a hidden Windows child process
  cannot change smart quotes or other Unicode before Node parses the snapshot.
  Return references are selectable text only. No `session.send`, writer resume, approval, or answer
  transport.

## Qualification

`CanvasReadOnlyBoundary` exercises the connected refresh path through the native package fixture and
verifies that owner files are not changed by the viewer. This is not App installation, App rendering
or live observation qualification. See the [operator guide](../../planning-execution-canvas.md).
Selector fixtures split omitted input, empty/null input, source switches, inventory errors and
confinement into focused cases to stay within the existing 60-second command limit.
