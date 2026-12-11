# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- Epic decision, 2026-12-10: operator confirmed the five-child cut in 244119 - skill-evolution.
  This child reviews actual safeguards first and tightens demonstrated gaps; implementation depends
  on 7f4904 - planning-agreement's priority/constraint interface.
- The incident is operator-reported and its source is missing. Current runner behavior is not
  evidence of universal harness coverage. No time/token cap or elapsed-time cancellation is selected.
- Historical context extends 6e586b - intent-aligned-factory-execution and
  367e9a - simple-review-to-plan-workflow; current intent/contracts take precedence.
- Child requirements, selected runtime, recovery bounds and any boundary changes await `/cip`.
  This record is provenance for the cut, not implementation approval.
