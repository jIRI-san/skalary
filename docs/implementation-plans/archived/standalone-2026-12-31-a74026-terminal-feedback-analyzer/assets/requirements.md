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
| REQ-1 | Ship a thin native analyzer profile and prove one live Copilot App handoff. | `file:docs/implementation-plans/standalone-2026-12-31-a74026-terminal-feedback-analyzer/assets/logs/live-app-handoff.md#exists` records host-observed installed profile and destination, disposable exact refs, one keyed admission and its matching validator-accepted assessment. No offline-only substitute. | 1.1 | Must |
| REQ-2 | Preserve existing feedback and on-demand behavior. | `test:FactoryFeedback.TerminalReplay` covers unauthorized artifacts, pending uncertain delivery with no resend, and valid terminal assessment; use existing `RunAdvice*` fixtures if the shared advice path changes. No transport/schema migration, new destination on resume, or on-demand notification. | 1.2 | Must |
