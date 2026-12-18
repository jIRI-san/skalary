# Requirements

<!--
Every discovered edge case belongs in this table, assets/risks.md, or an explicit non-goal in assets/intent.md.
At final review, present every REQ ID, outcome, acceptable alternatives, validation and operator priority.
The operator assigns Must/Should/Could; TBD is pending, never an inferred Must or omission grant.
Keep the first four columns in this order for existing readers. State validation and any confirmed
alternative/optional omission branch in Acceptance Criteria; a priority alone does not define a branch.
Existing confirmed unclassified plans retain their semantics; no forced migration.
-->

| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Display saved plan reports and their read errors once, independently of structured run count and filters. | Delivered: `test:CanvasSavedReviewsIndependent` proves zero/one/multiple structured runs each render one saved group when content or an error exists, no group when both are absent, and structured-run filters cannot hide that group. Existing `test:CanvasReviewHistory` behavior remains intact. No alternative or omission branch is proposed. | 1.1 | Must |
