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
| REQ-1 | Deliver the selected immutable Git merge context to the existing offline builder. | With real local Git and public start/tick, prove `.` contains the committed root Dockerfile and `src/Qz/` fixture files at their original relative paths; a selected nested directory becomes the context root without siblings. Dirty/untracked checkout contents and linked-worktree metadata are absent. The payload identifies the verified merge, reviewed source, and the digest of those exact exported bytes (`test:FactorySnapshot.BuildContext`). No alternative outcome. | 1.1 | Must |
| REQ-2 | Pin the explicit selection at admission and block unsafe selection, export, or drift before build. | Missing, invalid, absolute and traversal selections refuse start; a missing tree or link/gitlink refuses export; editing the path after start refuses identical-key replay and blocks the resumed tick without builder dispatch (`test:FactorySnapshot.Admission`). No alternative outcome. | 1.1 | Must |
| REQ-3 | Preserve the repository-owned `application` demos and document the explicit setting without a migration. | Existing offline test delivery and the simulated loopback deploy tick stay usable with `application` (`test:FactoryIntegration.TestLifecycle`, `test:FactoryLoop.DeploymentIdentity`). Starter config and operator docs show the explicit path, root/subtree semantics and no migration; local publisher source only (`file:docs/factory-loop/repository-integrations.md#contains:buildContextPath`). No alternative outcome. | 1.1 | Must |
