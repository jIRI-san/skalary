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
| REQ-1 | Keep a useful, truthful recent-history projection within the existing byte budget while retaining stored data and explicit selected-record failures. | Delivered: `test:CanvasReviewHistoryBoundedView` proves below/at/above 8 MiB behavior, most-recent-file-update selection including an updated old run and deterministic ties, accurate omission/local-access notices, selected bytes within budget, unchanged hashes of every retained file and explicit selected corrupt/unsafe-record errors without hiding independent plan/session sources. Omitted contents remain unexamined, not validated or resolved. Existing `test:CanvasReviewHistory` behavior remains intact. No alternative or omission branch is proposed for this selected outcome. | 1.1 | Must |
