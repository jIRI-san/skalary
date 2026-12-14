# Requirements

Operator assigned Must to REQ-1 through REQ-6 and confirmed the final plan on 2026-12-11.
DEC-1 through DEC-5 form the confirmed agreement.

| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Capture the needed outcome and acceptable simpler alternatives before developing a stricter design. | A planning replay exposes realtime status as optional when delayed status is acceptable; no invented freshness threshold or mandatory feature. Materially ambiguous tolerance produces one focused question; confirmed tolerance is reused. Operator wording and planner-added precision remain distinguishable. Verify with `test:agreement-tolerance` plus direct observation of the bounded replay. | 1.1, 3.1 | Must |
| REQ-2 | Present every requirement with validation and operator-assigned Must/Should/Could priority in the existing final agreement. | Final review covers every REQ ID, intended outcome, applicable alternatives, validation and explicit operator priority. Consequential planner-added requirements are identified for selection. A missing/ambiguous priority or details-only answer leaves affected confirmation pending. Selected revisions enter existing protected assets and the same final confirmation; no second lifecycle. Verify with `test:agreement-final-review` and a replay including a revision and details-only answer. | 1.1, 3.1 | Must |
| REQ-3 | Expose proposed change impacts and check project/plan limits without treating examples as bans. | Planning names relevant proposed changes, applicable limits and sources; operator selections become implementor instructions. A new-library conflict is explained with alternatives and rough effort rather than silently adding the library or building a large substitute. Known conflicts are checked in planning; newly discovered ones follow DEC-3 in implementation. Actual limit changes retain owning authorization; unrelated admitted work remains available. Verify with `test:agreement-boundaries` and the bounded library-conflict replay. | 1.1, 2.1, 3.1 | Must |
| REQ-4 | Apply priority-specific decision ownership rather than escalating every implementation question. | Blocked Must asks the operator and is not autonomously downgraded. The existing orchestrator evaluates Should and may choose a confirmed alternative, omit with reason/notification, or escalate. Could permits the implementor to choose a confirmed alternative or omit with reason/notification. No extra reviewer. Routine in-bounds work asks no permission. Unavailable operator input blocks affected work/dependents only; unattended/factory discretion does not override this rule. Verify with `test:agreement-priority-routing`, including all three priorities and an in-bounds no-prompt case. | 2.1, 3.1 | Must |
| REQ-5 | Permit completion with explicit authorized omissions without claiming omitted functionality was delivered. | Dispositions identify requirement/step, implemented result or acceptable alternative or authorized omission, deciding role, reason and consequence in the existing record/handback. Completion requires each required outcome's current proof or a confirmed authorized optional disposition. Omission cannot satisfy a dependency needing the absent behavior, waive a human gate, turn failed functional evidence into a pass or rewrite protected criteria. Final handback separates delivered outcomes and omissions. Verify with `test:agreement-dispositions` in disposable Git plans: resume, optional omission, unauthorized Must omission and a Must dependent on omitted functionality. | 2.2, 3.1 | Must |
| REQ-6 | Preserve existing plans and confirmation/evidence authority while publishing through native owners. | Confirmed plans lacking the agreement retain existing behavior without inferred priorities, new skip authority or forced migration. New/replanned agreements retain Git criteria protection and exactly the evidence types `test:`, `file:`, `review:`. Existing publisher tooling synchronizes affected native packages. Owning design/operator documentation explains priorities and omissions. Verify with `test:agreement-compatibility` and focused installed-consumer checks; no shadow policy or unrelated migration. | 1.1, 2.2, 3.1 | Must |

## Validation scope

The six `agreement-*` selectors are planned regression IDs, not currently passing evidence.
Extend existing `tests/skalary/PlanIntent.Tests.ps1`, `PlanState.Tests.ps1`,
`PlanningContext.Tests.ps1` and `NativePluginPlanning.Tests.ps1` where changed behavior belongs.
Use `scripts/skalary/Run-UnitTests.ps1 -TestPath <affected files> -EvidenceTestId <applicable IDs>`
once per compatible source/scope; retain existing focused deadlines.

Instruction-content tests prove that shipped policy/templates carry the contract, not that a live
model obeys it. The bounded planning/execution demonstration exercises status and library-conflict
cases and reports actual observations. Label synthetic fixtures as synthetic. Do not claim live
App, CLI, VS Code or factory qualification from static checks or one host's result.
