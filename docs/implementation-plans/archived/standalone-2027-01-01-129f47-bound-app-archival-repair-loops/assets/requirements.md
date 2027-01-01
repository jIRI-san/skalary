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
| REQ-1 | Bound the authorized local App sign-off loop without routine prompts. | `test:CiCoordinator.BoundedArchiveRetry`: initial review plus one automatic retry after verified in-scope repair; no extra unchanged advisory acknowledgment. New run ID, source commit or base movement does not refill the limit; review not started does not count; an active or unresolved prior attempt is not repeated. A clean live result still gates archival. | 1.1 | Must |
| REQ-2 | Catch shared-contract gaps before handoff. | `test:CiCoordinator.ArchiveContractProof`: replay a changed record with multiple readers, exercise one meaningful negative case and carry the affected regression into sign-off; an internal-only change adds no checklist. Static tracing can explain scope but cannot replace missing required executable proof. | 2.1 | Must |
| REQ-3 | Give the operator one actionable choice when the loop cannot make progress. | `test:CiCoordinator.ArchiveExhaustionDecision`: exhaustion or concrete no-progress produces a handback with criteria, delivered and missing outcomes, first failing boundary, attempted fixes, evidence and options. Only a specific authorized extension after a new hypothesis and proof target can permit another attempt; inspection, stop, silence and details do not. | 1.2 | Must |
| REQ-4 | Reuse observed failure cases in later planning. | `test:RunAdvice.ArchivePlanningLesson`: an authorized planner reads a cited case and proposes a scoped risk or proof improvement; unavailable history stays explicit. The existing handback is sufficient when analyzer access is unavailable; nothing updates confirmed criteria automatically. | 2.2 | Must |
