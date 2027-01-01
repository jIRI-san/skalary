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
| REQ-1 | One named chat rule yields a source-linked review task with concise match context in the next generated weekday brief. | Save a rule through the `/pw-config` flow and submit a positive result for one exact, approved, eligible synthetic Teams transcript. Observe an undated checkbox, concise paraphrase and returned source in the same Markdown task record, and the task in the `Undated` bucket of a brief generated after the visit. An unresolved wiki topic does not block this task. No standalone note or refresh of a previously generated brief is needed. `test:PersonalWiki.MeetingRuleTask` | 1.1 | Must |
| REQ-2 | Manage several named rules in chat and evaluate them within the existing approved sync scope without duplicate tasks. | List, add, edit and pause rules for the bound wiki. Two active rules match one eligible occurrence independently; an unrelated, paused or nonmatching rule creates nothing. A repeat or rename preserves the existing task and completion; the next distinct occurrence can trigger again. Unapproved, denied, missing, or mismatched transcript evidence cannot write tasks; a change between inspection and completion rejects the stale result. Preserve ordinary sync with no approved active rules. `test:PersonalWiki.MeetingRuleLifecycle` `test:PersonalWiki.MeetingRuleAdmission` | 1.2 | Must |
| REQ-3 | Show which rule triggered which meeting in Wiki Overview. | The bound vault's Meeting review shows the saved rule label, meeting title/time and short match context, including after a rule rename or task completion. A plain grouped or flat read-only list is sufficient; no editor, filtering or transcript display. Existing review still works without the rule feature configured. `test:PersonalWiki.MeetingRuleOverview` | 2.1 | Must |
