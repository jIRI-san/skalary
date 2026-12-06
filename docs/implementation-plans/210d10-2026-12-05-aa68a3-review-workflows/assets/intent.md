# Intent

## Goal

Help a human review the right PR changes in a separate local checkout, and qualify whether Copilot's built-in security specialist can improve Skalary's direct review.

## Desired outcome

An installed `/review-pr` focuses on the selected PR's committed delta against its actual target and presents provider-appropriate review instructions. `/cr` documents the specialist boundary; a runtime call is proposed only where capability and role policy are established.

### Selected operator wording and confirmed interpretation

- Source/date: epic `210d10`, [Decomposition notes, child 4](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md#decomposition-notes), baseline `fbdca837f29d0807e2e7a06a5dd19f416ac50604`; parent planning handoff, 2026-12-05.
- Epic wording: “Qualify using Copilot's `/security-review` capability from `/cr` and add a `/review-pr` skill for local branch comparison and provider-specific human review. Keep host and provider boundaries explicit.”
- Parent handoff wording: “check out the selected PR in a fresh worktree, open it in a new VS Code window, and focus committed changes against the actual target branch (main only if that is the target).”
- Confirmed interpretation: The epic owns the cut; this child has no declared epic prerequisite. The parent relayed the operator's `DEC-1` selection on 2026-12-05: admit the specialist only in a proven existing `/cr` slot after exact scope, completion and current role/budget compatibility are qualified; otherwise leave runtime unchanged. No live route is qualified.
- Comparison interpretation selected by the operator on 2026-12-05: opening the isolated worktree and handing off the verified exact comparison satisfies the focus goal; a manual Graph action or exact Git comparison is acceptable. Automatic diff focus is not required.
- Final criteria confirmation, relayed by the parent on 2026-12-05: the goal, `REQ-1` through `REQ-5`, risks, both decisions and caller-visible promises are confirmed for a local criteria baseline.
- Historical planning scope/exception (superseded only as stated below): This confirmation authorizes the local criteria baseline only, not a scan, live qualification, implementation, implementation workers, provider writes, native-source approval, publication, push or merge. Parent owns the epic index and routes consequential choices.

### Later local-work decision (confirmed)

- Source/date: on 2026-12-06, the coordinating parent selected "Confirm bounded local-work criteria" through the scoped final-confirmation gate under the user's delegated epic authority. This does not claim that the user personally selected it.
- Confirmed interpretation: `DEC-3` permits unattended local implementation and tests within `REQ-1` through `REQ-5` and `DEC-1`/`DEC-2` only after separate execution admission. It supersedes the historical planning-only limit only for that admitted local work, not its excluded actions.
- No caller-visible boundary change: product outcomes, acceptance checks, qualification requirements and human step 1.3 stay unchanged. Local fixtures do not qualify live behavior; a blocked step or prerequisite stays blocked while truly independent admitted work may proceed.
- This confirmation grants no implementation, worker, native-source admission or `/ci` authority. The proposed `dc4564ede73bfa68c63ec71d6e6de93cad4431c2` native tuple is not approved; no runtime, root or version substitution is authorized.

## Success signals

- With diverged PR and target branches, a fresh checkout opens separately with a comparison that excludes target-only changes and original worktree edits.
- GitHub and Azure DevOps get distinct human review instructions. Local committed comparison does not depend on an extension.
- `/cr` distinguishes a discoverable slash command, a callable task, and a qualified exact-scope integration; its evidence and verdicts stay honest when the specialist cannot be used.

## Non-goals

- Provider repair, uncertain creates, stacking, post-merge retargeting and surviving review evidence belong to child 7. `/review-pr` does not write provider state, author reviews or fix code.
- No Graph automation extension, GitLens dependency, automatic editor trust or unsupported slash chaining. No secret-scanning opt-in, new detector or shared model-policy change.

### Delegated discretion and deferred choices

- Authorized here: local research, official public evidence, native scaffolding, planning review and the local criteria baseline.
- Selected by the operator: `DEC-1` admits only a qualified existing specialist slot; no route is yet qualified.
- Selected by the operator: `DEC-2` permits a manual Graph action or exact Git comparison rather than automatic focus.
- Live qualification and implementation require separate authorization.

## Definition of done

- Planning: confirmed criteria, caller promises, risks, focused checks and elapsed estimates inside this child only.
- Eventual delivery (not authorized here): native skill and provider handoffs demonstrated; each security route either qualified or explicitly unsupported.
