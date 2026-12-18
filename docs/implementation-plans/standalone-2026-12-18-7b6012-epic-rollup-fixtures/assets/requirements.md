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
| REQ-1 | Repair the eight stale successful epic-rollup setups while retaining their intended assertions and production admission. | Delivered: `test:ci-selects-next-child-plan` runs the existing selected context with the eight previously failing cases reaching and passing their unchanged assertions; the working blocked-sibling control still passes. Successful setup uses separate Scaffold and Attach calls; deliberately invalid calls remain rejection tests. No alternative or omission branch is proposed. | 1.1 | Must |
