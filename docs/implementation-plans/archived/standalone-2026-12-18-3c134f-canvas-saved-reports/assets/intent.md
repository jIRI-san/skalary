# Intent

Operator confirmed the final agreement on 2026-12-18 and assigned REQ-1 Must.

## Goal

Restore independent access to a selected plan's saved review reports.

## Desired outcome

Render one saved-report group, including explicit read failures, regardless of structured run count or filters.

### Operator request summary and confirmed interpretation

- Source/date: operator in this App planning conversation, 2026-12-18.
- Request summary: plan follow-ups 1 through 3, archive item 4, and keep the confirmed scope boundaries.
- Final agreement: "Confirm all as Must" on 2026-12-18 confirms the displayed outcome, proof and limits; it does not authorize implementation.
- Confirmed interpretation: select maintenance option 1's local renderer fix and its expanded conditional boundaries for drafting, not implementation.
- Scope/exception: one independent group when reports or a read error exist; no group when both are absent.
- Needed outcome and acceptable simpler alternatives: move the existing group outside the structured-run loop. Keep the existing drawer rather than add another UI.
- Optional quality improvements and consequential planner-added precision: none beyond the confirmed zero/one/multiple-run and filter-independent behavior. Native App qualification is not proposed.

## Success signals

- One saved report yields one copy with zero, one or several structured runs; an error-only source stays visible.
- Filtering structured runs does not hide the saved-report group.

## Non-goals

- Reconstructing missing reports or historical decisions; storage changes; redesigning the drawer; implementing the separate bounded-history plan.

### Delegated discretion and deferred choices

- Authorized choice and bounds: implementor chooses private markup and fixture organization within the existing reader, renderer and inert-Markdown boundaries.
- Deferred choice, owner, and resolve-or-stop condition: no unresolved priority or behavior choice remains. A storage or authority change returns to this planning conversation.

## Definition of done

- REQ-1 is demonstrated by the focused existing local fixture route, its design note is updated, and no unrelated behavior is changed. Planning completion is not implementation completion.
