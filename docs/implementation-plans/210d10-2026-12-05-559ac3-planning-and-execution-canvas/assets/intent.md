# Intent

## Goal

Give plan authors and operators one Copilot App panel to see what they decided, what remains open,
and what the current run is doing, without moving workflow ownership into the panel.

## Desired outcome

In `/cip`, show captured intent, settled decisions, unresolved points, and the RFC and diagrams once
the planning workflow has written them. Return to open points or revisit a decision through existing
planning. In `/ci`, show phases and steps, child sessions and their assignments, running Podman
containers when observable, autonomous decisions, progress and blockers.

### Selected operator wording and confirmed interpretation

- Source/date: [Epic `210d10`](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md),
  Goal and Decomposition notes; parent handoff, 2026-12-05.
- Selected operator wording recorded in the epic: “go through all the changes mentioned in the document and prepare a implemenatation plna for them”
- Approved epic interpretation for this child: plan a canvas view over planning/execution state;
  child 3 (`0ebae0 — planning-execution-workflow`) owns the state-source contract. Operator
  confirmed that contract through the parent against committed baseline
  `8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`. This approves the interface prose, not implemented
  behavior or this plan's requirements. The view is not a second state store, approval mechanism or
  source of execution authority.
- **Child 3 DEC-6 / REQ-9 inherited as this plan's REQ-7:** Every generated human-facing plan
  reference shows its canonical six-character ID and readable slug. This is display text; machine
  IDs, arguments and dependency markers retain their existing formats. ID-only `/ci` input still
  works.
- Scope of this worktree: refine draft `559ac3 — planning-and-execution-canvas` against the
  confirmed owner contract. Criteria, host choice and implementation remain unconfirmed; no canvas
  implementation is authorized.

## Success signals

- A plan author can tell what is settled, what is unresolved, and where the existing conversation
  handles the decision; a draft RFC is not shown as approved.
- An operator can distinguish accepted progress, observed activity and unavailable observations,
  including whether a worker or container can be attributed to this run.
- Generated plan references remain actionable and unambiguous in every human-facing surface.

## Non-goals

- New approval, editing, orchestration, runner, run-history service or transcript crawler.
- Changes to the producer workflow owned by child 3; no other sibling is a prerequisite.
- Canvas code, prototypes, execution, workers, publication, pushes or merges in this planning turn.

### Delegated discretion and deferred choices

- Authorized now: read-only research and draft this child's assets, without updating the epic index.
- Parent-routed operator selection, 2026-12-05: apply the three pre-confirmation review
  corrections to this draft only. This authorizes draft edits, not final criteria confirmation or
  implementation.
- Deferred: final state projection, qualified distribution and supported host/scope. The parent
  routes consequential operator choices. Stop the affected draft where a source or handoff cannot
  be verified; do not infer support or narrow the outcome.

## Definition of done

- For this handoff: preserve the confirmed source contract as prose evidence, refine the design and
  acceptance checks, run the installed `/cip` pre-confirmation review, and request operator
  confirmation through the parent. Confirmation of child 3's contract does not confirm this plan.
