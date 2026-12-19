# Intent

## Goal

Help a human review the right PR changes in a separate local checkout, and demonstrate one bounded invocation of Copilot's existing security specialist on an inert fixture.

## Desired outcome

An installed `/review-pr` focuses on the selected PR's committed delta against its actual target and presents provider-appropriate review instructions. One separately admitted specialist invocation records whether the task was called and returned a response. `/cr` runtime routing stays unchanged; a response proves neither security coverage nor exact scope.

### Operator request summary and confirmed interpretation

- Source/date: epic `210d10`, [Decomposition notes, child 4](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md#decomposition-notes), baseline `fbdca837f29d0807e2e7a06a5dd19f416ac50604`; parent planning handoff, 2026-12-05.
- Epic request: qualify the built-in security review in the existing `/cr` flow and add `/review-pr` with explicit host and provider boundaries.
- Parent handoff: inspect the selected PR in a separate worktree and VS Code window against its verified target branch. Use `main` only if it is the actual target.
- Confirmed interpretation: The epic owns the cut; this child has no declared epic prerequisite. The parent relayed the operator's `DEC-1` selection on 2026-12-05: admit the specialist only in a proven existing `/cr` slot after exact scope, completion and current role/budget compatibility are qualified; otherwise leave runtime unchanged. No live route is qualified.
- Comparison interpretation selected by the operator on 2026-12-05: opening the isolated worktree and handing off the verified exact comparison satisfies the focus goal; a manual Graph action or exact Git comparison is acceptable. Automatic diff focus is not required.
- Final criteria confirmation, relayed by the parent on 2026-12-05: the goal, `REQ-1` through `REQ-5`, risks, both decisions and caller-visible promises are confirmed for a local criteria baseline.
- Historical planning scope/exception (superseded only as stated below): This confirmation authorizes the local criteria baseline only, not a scan, live qualification, implementation, implementation workers, provider writes, native-source approval, publication, push or merge. Parent owns the epic index and routes consequential choices.

### Later local-work decision (confirmed)

- Source/date: on December 6, 2026, the coordinating parent confirmed the bounded local-work criteria through the scoped gate under delegated epic authority. This was not a direct operator confirmation.
- Confirmed interpretation: `DEC-3` permits unattended local implementation and tests within `REQ-1` through `REQ-5` and `DEC-1`/`DEC-2` only after separate execution admission. It supersedes the historical planning-only limit only for that admitted local work, not its excluded actions.
- No caller-visible boundary change: product outcomes, acceptance checks, qualification requirements and human step 1.3 stay unchanged. Local fixtures do not qualify live behavior; a blocked step or prerequisite stays blocked while truly independent admitted work may proceed.
- This confirmation grants no implementation, worker, native-source admission or `/ci` authority. The proposed `dc4564ede73bfa68c63ec71d6e6de93cad4431c2` native tuple is not approved; no runtime, root or version substitution is authorized.

## Success signals

- With diverged PR and target branches, a fresh checkout opens separately with a comparison that excludes target-only changes and original worktree edits.
- GitHub and Azure DevOps get distinct human review instructions. Local committed comparison does not depend on an extension.
- The specialist check distinguishes an actual invocation and returned response from an uncalled, failed, interrupted or incomplete task. No result is presented as security coverage, exact-scope qualification or a clean security review.

## Non-goals

- Provider repair, uncertain creates, stacking, post-merge retargeting and surviving review evidence belong to child 7. `/review-pr` does not write provider state, author reviews or fix code.
- No Graph automation extension, GitLens dependency, automatic editor trust or unsupported slash chaining. No secret-scanning opt-in, new detector or shared model-policy change.

### Delegated discretion and deferred choices

- Authorized here: local research, official public evidence, native scaffolding, planning review and the local criteria baseline.
- Historical `DEC-1` admitted only a qualified existing specialist slot; the scoped confirmation below replaces qualification with an invocation demonstration, not routing permission.
- Selected by the operator: `DEC-2` permits a manual Graph action or exact Git comparison rather than automatic focus.
- Live qualification and implementation require separate authorization.

## Definition of done

- Planning: confirmed criteria, caller promises, risks, focused checks and elapsed estimates inside this child only.
- Eventual delivery (not authorized here): native skill and provider handoffs demonstrated; one admitted specialist invocation and its actual outcome documented without claiming coverage or enabling routing.

## Scoped simplification (confirmed)

- December 6 selection: narrow the draft to invocation-only scope. The earlier coordinator paraphrase was context, not verified operator consent or authorization to test.
- Confirmed interpretation: replace per-host/scope qualification in `REQ-4`, `RISK-4`, `DEC-1` and step 2.1 with one bounded, read-only invocation on a disposable inert fixture in the selected current host. Step 2.2 documents the observed result and limits; `REQ-5` preserves budgets and non-clean failure semantics without adding runtime routing.
- Final confirmation: the December 6 input gate approved the revised invocation-only criteria, covering intent, requirements, risks, decisions and caller promises. It did not authorize a live invocation or execution admission.
- Explicit exclusions: no host/scope matrix, coverage claim, scan of this repository, automatic retry, routing enablement or extra live call. Criteria confirmation still does not authorize the invocation or change the pinned execution identity.
- Unchanged: accepted 1.1 and its journal history, provider requirements and blocked 1.2, human 1.3, comparison `DEC-2`, and `DEC-3`'s separate execution/admission gates.
