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
| REQ-1 | File into and browse a project tree. | In a fresh vault with three project roots and an identically named area in two of them, an explicit four-level path under one project creates its needed descendants and files the new note there. The expandable sidebar opens that topic's notes and the note reader shows its breadcrumb, without mixing in the other project's notes. Inbox remains accessible. `test:PersonalWiki.ProjectTree` | 1.1 | Must |
| REQ-2 | Automatically categorize new captures and grow distinct areas. | A pathless capture with a clear project and topic reuses the deepest fitting existing topic. An inferred new area with a distinct corroborating saved capture in the same project creates a branch and files the new note without moving the earlier one. An unsupported new area uses a clear existing ancestor; unclear project identity uses Inbox. `test:PersonalWiki.ProjectRouting` | 2.1 | Must |
| REQ-3 | Bound branch changes to the authorized capture. | Invalid or stale vault/branch proposals cannot create topics or file notes, including a missing or other-project parent, duplicate sibling, fifth level, or prior evidence from another project. A repeated source does not create a branch or rewrite its note; read-denied input creates neither branch nor note. Distinguish rejected selectors from admitted Inbox or ancestor fallback. `test:PersonalWiki.ProjectRoutingGuards` | 2.1 | Must |
