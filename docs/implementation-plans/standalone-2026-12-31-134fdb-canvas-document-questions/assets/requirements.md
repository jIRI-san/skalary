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
| REQ-1 | Ask about a selected passage in Plan docs from the reader. | Selecting text and explicitly sending a nonempty question queues one message in the current session with that question, quote, and the correct plan file reference. Cancel, stale source, and invalid input send nothing; a same-document refresh does not lose the question draft. Sending does not alter the plan. Prove with `test:PlanningCanvas.DocumentQuestion` and observe the contextual question and answer in the local App in 1.2. No alternate delivery route approved. | 1.1, 1.2 | Must |
| REQ-2 | Ask about a selected passage in Wiki Overview with the same interaction. | The same selection, preview, Send/Cancel, and chat outcome work in the open Wiki reader. Use the correct note reference from the bound vault; send no excerpt for a stale selection or switched vault. Do not include linked content or change vault data. Prove with `test:PersonalWiki.DocumentQuestion` and observe the contextual question and answer in the local App in 2.2. No alternate delivery route approved. | 2.1, 2.2 | Must |
