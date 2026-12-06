# Decisions

DEC-1–DEC-6 record operator-confirmed planning policy. Their confirmation authorizes plan criteria
only; it does not grant publication, implementation, or execution permission. DEC-7 is a separate
operational decision confirmed by the coordinating parent through the `/cip` input gate under
delegated coordination; this is not a claim of personal user confirmation. It does not change
product acceptance or grant publication authority, and `/ci` remains blocked until its committed
criteria baseline passes the normal check.

- DEC-1 [Operator-selected, 2026-12-05 via parent] - **Offer only when plan publication is
  requested**. No automatic offer at planning handoff; requesting implementation publication alone
  does not request plan publication. A request to publish the plan uses a separate plan-only PR,
  subject to existing publication authorization. This does not add a remote review/merge prerequisite
  to   `/ci` or change its local Git admission. REQ-1 carries the selection into the confirmed criteria;
  recording it authorizes no publication.
- DEC-2 [Operator-confirmed, 2026-12-05] - Use the existing owner record for each follow-up. `/cip` promotes actual
  intent and binding decisions into `assets/intent.md` and `assets/decisions.md` via confirmation;
  use the existing optional capture path for a small pending/disposition recap when that record
  has no home. `/ci` retains ordinary App decisions in `assets/unattended-decissions.md` and
  issue choices in the typed journal; use existing bounded metadata/run handback or capture for
  uncovered follow-ups. Link rather than duplicate decisions. No transcript or protected mutation.
- DEC-3 [Operator-confirmed, 2026-12-05] - Report a consequential observation at the next permitted coordination
  response point: start, substantive progress, blocker/changed next action, or accepted completion.
  Keep it short, distinguish source activity from proof, and suppress duplicates. Existing role
  budgets, wait/redirect behavior and deterministic command deadlines remain unchanged.
- DEC-4 [Operator-confirmed, 2026-12-05] - Keep the RFC estimate as rough implementation effort (time range plus
  assumptions) and complexity (1–10 with uncertainty/coordination rationale). Keep existing
  step sizes and per-option estimates. Use the epic's five-minute target and ten-minute exception
  on actual selected validation elapsed; no runtime enforcement or metric schema.
- DEC-5 [Operator-confirmed, 2026-12-05] - Publish the existing ownership/read contract in the normal workflow
  documentation. Consumers distinguish exact recorded facts from live observations and unresolved
  questions. The original planning conversation handles decisions; there is no generic return
  token, decision API, or approval side effect.
- DEC-6 [Operator-confirmed, 2026-12-05] - Every human-facing plan reference generated in
  conversation, handoffs, logs, documentation or UI includes the six-character canonical plan ID
  and readable slug, e.g. `0ebae0 — planning-execution-workflow`. This is a plan ID, not a Git
  commit SHA or confirmation digest. Preserve machine identifier, command-argument and
  dependency-marker formats; ID-only `/ci` arguments remain valid. REQ-9 makes the rule
  testable; no schema or identity machinery is introduced.
- DEC-7 [Coordinator-confirmed under delegated coordination, 2026-12-05] - **Finish this child
  run as `local-work`.** The `/ci` child may make reversible implementation choices and select focused
  evidence within REQ-1–REQ-9. An alternative may proceed only when evidence shows it preserves the
  confirmed outcomes, acceptance, interfaces and scope; otherwise preserve recoverable work and
  leave affected steps and dependents open. A material intent, acceptance or scope change requires
  scoped `/cip` reconfirmation and a new committed criteria baseline. Human-only boundaries remain:
  human checklist steps; live/provider qualification; credential changes or bypass; deployment;
  issue close; and child/worker publication, push or merge. The existing authenticated Copilot
  runtime required for this admitted in-context `/ci` run may be used without changing or exporting
  credentials. The parent-controlled merge of a fully finished source branch to `main` is a
  separate later action under the user's direct delegation to the parent, not part of this child
  finish. This decision and a planning marker grant no publication or provider authority.
  No issue-specific `unattended-agreement` block applies unless an issue is admitted.
