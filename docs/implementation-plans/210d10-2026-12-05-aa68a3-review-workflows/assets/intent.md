# Intent

## Goal

Help a human review the right PR changes in a separate local checkout, and qualify whether Copilot's built-in security specialist can improve Skalary's direct review.

## Desired outcome

An installed `/review-pr` focuses on the selected PR's committed delta against its actual target and presents provider-appropriate review instructions. `/cr` documents the specialist boundary; a runtime call is proposed only where capability and role policy are established.

### Selected operator wording and confirmed interpretation

- Source/date: epic `210d10`, [Decomposition notes, child 4](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md#decomposition-notes), baseline `fbdca837f29d0807e2e7a06a5dd19f416ac50604`; parent planning handoff, 2026-12-05.
- Epic wording: “Qualify using Copilot's `/security-review` capability from `/cr` and add a `/review-pr` skill for local branch comparison and provider-specific human review. Keep host and provider boundaries explicit.”
- Parent handoff wording: “check out the selected PR in a fresh worktree, open it in a new VS Code window, and focus committed changes against the actual target branch (main only if that is the target).”
- Confirmed interpretation at this handoff: Research and draft only. The epic owns the cut; this child has no declared epic prerequisite. The parent relayed the operator's `DEC-1` selection on 2026-12-05: admit the specialist only in a proven existing `/cr` slot after exact scope, completion and current role/budget compatibility are qualified; otherwise leave runtime unchanged. This selection does not qualify a live route or confirm implementation criteria.
- Comparison interpretation selected by the operator on 2026-12-05: opening the isolated worktree and handing off the verified exact comparison satisfies the focus goal; a manual Graph action or exact Git comparison is acceptable. Automatic diff focus is not required.
- Scope/exception: No implementation, security scan, implementation workers, live provider writes, publication, push or merge. Parent owns the epic index and routes consequential choices. The planning-owned read-only review is permitted.

## Success signals

- With diverged PR and target branches, a fresh checkout opens separately with a comparison that excludes target-only changes and original worktree edits.
- GitHub and Azure DevOps get distinct human review instructions. Local committed comparison does not depend on an extension.
- `/cr` distinguishes a discoverable slash command, a callable task, and a qualified exact-scope integration; its evidence and verdicts stay honest when the specialist cannot be used.

## Non-goals

- Provider repair, uncertain creates, stacking, post-merge retargeting and surviving review evidence belong to child 7. `/review-pr` does not write provider state, author reviews or fix code.
- No Graph automation extension, GitLens dependency, automatic editor trust or unsupported slash chaining. No secret-scanning opt-in, new detector or shared model-policy change.

### Delegated discretion and deferred choices

- Authorized here: local research, official public evidence, native scaffolding and edits confined to this draft.
- Selected by the operator: `DEC-1` admits only a qualified existing specialist slot; no route is yet qualified.
- Selected by the operator: `DEC-2` permits a manual Graph action or exact Git comparison rather than automatic focus.
- Final criteria remain unconfirmed until the operator explicitly confirms them.

## Definition of done

- Draft: evidence, caller promises, risks, focused checks and elapsed estimates, and pending decisions inside this child only.
- Eventual delivery (not authorized here): native skill and provider handoffs demonstrated; each security route either qualified or explicitly unsupported. Final criteria remain unconfirmed.
