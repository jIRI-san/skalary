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
| REQ-1 | Send a question or action request about a selected passage from Plan docs. | With the existing Ask Copilot composer and preview, explicitly sending a nonempty draft queues one message in the owning session. Chat shows the typed message and `Selected passage · <filename>`; the model also receives the exact displayed quote and full plan file reference as data. Cancel, stale source, and invalid input send nothing; same-document refresh retains the draft. Sending does not alter the plan. Prove with `test:PlanningCanvas.DocumentQuestion`; observe the compact message and contextual response in the local App in 1.2. No alternate delivery route approved. | 1.1, 1.1a, 1.2 | Must |
| REQ-2 | Send a question or action request about a selected passage from Wiki Overview with the same interaction. | The same composer, preview, Send/Cancel, compact chat display and contextual delivery work in the open Wiki reader. The model receives the exact quote and full note reference from the bound vault, not linked content. Stale selections and switched vaults send nothing. Sending does not change vault data. Prove with `test:PersonalWiki.DocumentQuestion`; observe the compact message and contextual response in the local App in 2.2. No alternate delivery route approved. | 2.1, 2.1a, 2.2 | Must |
