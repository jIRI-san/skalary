# Intent

## Goal

Help a human review the right PR changes in a separate local checkout, and qualify whether Copilot's built-in security specialist can improve Skalary's direct review.

## Desired outcome

An installed `/review-pr` focuses on the selected PR's committed delta against its actual target and presents provider-appropriate review instructions. `/cr` documents the specialist boundary; a runtime call is proposed only where capability and role policy are established.

### Selected operator wording and confirmed interpretation

- Source/date: epic `210d10`, [Decomposition notes, child 4](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md#decomposition-notes), baseline `fbdca837f29d0807e2e7a06a5dd19f416ac50604`; parent planning handoff, 2026-12-05.
- Epic wording: “Qualify using Copilot's `/security-review` capability from `/cr` and add a `/review-pr` skill for local branch comparison and provider-specific human review. Keep host and provider boundaries explicit.”
- Parent handoff wording: “check out the selected PR in a fresh worktree, open it in a new VS Code window, and focus committed changes against the actual target branch (main only if that is the target).”
- Confirmed interpretation at this handoff: Research and draft only. The epic owns the cut; this child has no declared epic prerequisite. This draft does not confirm implementation criteria or resolve open choices.
- Scope/exception: No implementation, security scan, workers, live provider writes, publication, push or merge. Parent owns the epic index and routes consequential choices.

## Success signals

- With diverged PR and target branches, a fresh checkout opens separately with a comparison that excludes target-only changes and original worktree edits.
- GitHub and Azure DevOps get distinct human review instructions. Local committed comparison does not depend on an extension.
- `/cr` distinguishes a discoverable slash command, a callable task, and a qualified exact-scope integration; its evidence and verdicts stay honest when the specialist cannot be used.

## Non-goals

- Provider repair, uncertain creates, stacking, post-merge retargeting and surviving review evidence belong to child 7. `/review-pr` does not write provider state, author reviews or fix code.
- No Graph automation extension, GitLens dependency, automatic editor trust or unsupported slash chaining. No secret-scanning opt-in, new detector or shared model-policy change.

### Delegated discretion and deferred choices

- Authorized here: local research, official public evidence, native scaffolding and edits confined to this draft.
- Deferred to parent/operator: `DEC-1` (admit an exact-scope specialist route or document only), `DEC-2` (manual comparison focus or require automation). Keep affected criteria unconfirmed through the existing planning review and operator confirmation.

## Definition of done

- Draft: evidence, caller promises, risks, focused checks and elapsed estimates, and pending decisions inside this child only.
- Eventual delivery (not authorized here): native skill and provider handoffs demonstrated; each security route either qualified or explicitly unsupported. No mandatory `/cip` pre-confirmation design pass or applicability/selection ran under the no-worker instruction.
