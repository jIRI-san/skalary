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
| REQ-1 | Save a selected file or explanation to the leaf of an explicit hierarchy, creating missing root and descendants. | Delivered: In a disposable native-package vault, SaveDocument creates topicA -> section B -> subsection X, saves the selected original plus attachment byte-for-byte, and links the guide from X; an explanation uses the same destination route (`test:PersonalWiki.ExplicitHierarchySave`). | 1.1 | Must |
| REQ-2 | Apply the same explicit hierarchy behavior to capture, Inbox filing and topic creation. | Delivered: Each action reuses a partly existing chain or creates a missing root/children and returns the correct leaf result; capture retains the existing ProjectId/child-path API, and Inbox filing preserves note bytes and ID (`test:PersonalWiki.ExplicitHierarchyCommands`). | 1.2 | Must |
| REQ-3 | Support an explicit hierarchy for manually requested eligible meeting filing without widening authorization. | Delivered: Synthetic admitted eligible occurrence and draft file at the requested leaf; duplicate records create no unused hierarchy; pending/denied evidence, conflicting saved topic, and scheduled/inferred routes gain no creation permission (`test:PersonalWiki.ExplicitHierarchyMeetings`). | 2.1 | Must |
| REQ-4 | Preserve destination, identity and failure boundaries while sharing resolution. | Delivered: Sibling names/aliases reuse only within their parent; ambiguous, empty, excessive-depth and mixed-selector paths, stale vault and invalid/missing selected inputs create no hierarchy or content. Existing duplicates return their unchanged location without new branches. Existing TopicId, Inbox and repository routing still work. Injected I/O failure is reported without a success claim; empty requested topics may remain after a write interruption (`test:PersonalWiki.ExplicitHierarchyGuards`, `test:PersonalWiki.DocumentCapture`, `test:PersonalWiki.ProjectRouting`, `test:PersonalWiki.InboxMove`, `test:PersonalWiki.MeetingRecords`). | 1.1, 1.2, 2.1, 2.2 | Must |
| REQ-5 | Ship consistent skill guidance and the updated native plugin. | Delivered: Native fixture invokes the shipped helper and verifies all five writing skills describe explicit path creation and unchanged automatic behavior (`test:PersonalWiki.ExplicitHierarchyContracts`); design note documents the same behavior and the deterministic marketplace build succeeds (`file:docs/design-notes/architecture/personal-wiki.design.md#contains:Explicit`, `file:plugins/personal-wiki/plugin.json#exists`, `file:.github/plugin/marketplace.json#exists`). | 1.1, 1.2, 2.1, 2.2 | Must |

The operator confirmed the plan and assigned REQ-1 through REQ-5 Must on 2026-12-31.
All criteria require delivery; no omission or reduced functional alternative is approved.
New test IDs above are planned, not passing results.
