# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- Saved review: selected-plan Markdown report or explicit saved-report read error.
- Structured run: repository-wide DR/CR result and disposition trail, independently recorded.

## Actors and boundaries

- The PowerShell reader owns confined loading; the JavaScript renderer owns read-only presentation.

## Interfaces and ownership

- Read-PlanningCanvas supplies SavedReviews and SavedReviewsError beside Reviews; renderReviews places the saved group outside the structured-run cards.

## Invariants

- Missing records imply neither approval nor reconstructed history; report Markdown remains inert.
