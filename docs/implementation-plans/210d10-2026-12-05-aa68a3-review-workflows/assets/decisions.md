# Decisions

- **DEC-1 (confirmed) — admit only a proven existing slot.** The operator selected admitting the security specialist within an existing `/cr` slot only after exact scope, completion, and current role/budget compatibility are qualified; otherwise leave runtime unchanged. Retain direct-first routing and read-only review. A path-only review cannot accept an agent that actually reviewed the branch. This policy does not itself qualify any live route or authorize a scan. Effort 4/10, complexity 5/10.
- **DEC-2 (confirmed) — open and hand off the exact comparison.** Opening the isolated worktree in a new VS Code window and handing off the verified committed comparison satisfies the focus goal. A manual Graph action is acceptable when its endpoints match; otherwise use the exact Git comparison. Automatic diff focus is not required. A target-tip comparison can include target-only files when branches diverge, and Graph's inferred base may differ from the actual PR target. Effort 3/10, complexity 3/10.

The operator confirmed both decisions with the final criteria. Confirmation creates a local planning baseline only; implementation and live qualification need separate authorization.

## DEC-3 (confirmed through delegated final-confirmation gate) - bounded unattended local work

- **Finish:** `local-work`. After separate execution admission, preserve local implementation and focused evidence within `REQ-1` through `REQ-5` and `DEC-1`/`DEC-2`, then hand back exact progress and blockers. Exhausting admitted work is not whole-plan completion when qualification or human checks remain blocked.
- **Delegated discretion:** Reversible local implementation and test organization within those unchanged criteria. This later decision supersedes the historical planning-only scope only for separately admitted local work; it changes no product promise or acceptance threshold.
- **Excluded actions and human boundaries:** No live specialist, security or provider qualification; credential access/setup or shared profile changes; provider writes, publication, push, merge, deploy or issue close. Human step 1.3 remains human-only and cannot be completed by an agent. No native-source admission or `/ci` execution is granted by this criteria confirmation; the owner must separately admit the exact source/runtime tuple before dispatch. The proposed `dc4564ede73bfa68c63ec71d6e6de93cad4431c2` tuple is not approved. No runtime, root or version substitution.
- **Resolve or stop:** Material intent or caller-promise changes require scoped `/cip` reconfirmation. Changed criteria or host/runtime/native identity stop affected execution pending the corresponding criteria or admission decision; do not reset, substitute or infer approval. Preserve progress and all existing stop conditions.
- **Evidence and dependencies:** Fixture evidence stays fixture-only (`REQ-3`, `REQ-4`, `RISK-3`, `RISK-4`); no live support or specialist slot is qualified by this decision. Steps lacking required qualification remain blocked, as do their declared dependents. Step 2.1 is not admitted under this boundary, so dependent 2.2 cannot start. Independent admitted local work may proceed, but pending live checks in 1.2 and human check 1.3 cannot be credited. Unqualified `/cr` runtime stays unchanged (`DEC-1`, `REQ-5`).

This is a non-issue plan handoff, not issue admission. The coordinating parent selected "Confirm bounded
local-work criteria" through the scoped final-confirmation gate on 2026-12-06 under the user's delegated
epic authority; this does not claim that the user personally selected it. Confirmation and its committed
baseline do not grant execution admission. The completed planning review was not rerun.
