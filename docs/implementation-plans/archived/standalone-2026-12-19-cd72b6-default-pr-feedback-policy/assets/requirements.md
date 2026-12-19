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
| REQ-1 | Apply eligibility by default to interactive PR feedback. | Mock a mixed PR: known automation is excluded; a third-party or unverified item reaches classification only when explicitly selected on its exact current PR and revision. An author match, body marker or quoted command does not prove human-owner origin or count as selection. With no positive human-owner proof, use the existing operator picker, not a new source of trust. Changed, missing or resolved selected input cannot reuse selection; unselected bodies do not guide fixes or replies. Admitted bodies remain untrusted (`test:Pprc.DefaultFeedbackSelection`). | 1.1 | Must |
| REQ-2 | Preview and publish visibly prefixed replies under existing gates. | Focused fixtures cover inline and summary replies starting with literal `GHC: ` exactly once, including an already-prefixed draft. The operator sees the prefixed reply before release approval; only approved SHA substitution and the existing hidden marker may change it for posting. Preserve named edit approval, exact release approval, fresh target/thread checks, deduplication and the push-before-`Fixed` rule. No PR write on absent/stale approval; no reply after a failed or uncertain push (`test:PersonalFactory.InteractiveReview`). | 1.1 | Must |
