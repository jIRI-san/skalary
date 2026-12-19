# Intent

Confirmed context from epic 244119 - skill-evolution and the child interview on 2026-12-11.
The operator assigned Must to all six requirements and selected "Confirm plan" on 2026-12-11.
The historical interview progression below preserves rejected proposals and later dispositions;
DEC-1 through DEC-5 and the current requirements carry the confirmed meaning.

## Goal

Make the final planning agreement explicit about requirement priority, validation and permitted
changes, without adding routine permission prompts.

## Desired outcome

At the end of planning, the operator sees every requirement, how it will be validated and its
Must/Should/Could classification. The planner also exposes the key proposed changes so the operator
can impose relevant project/plan bounds and have the plan revised into clear implementor instructions.
Use the existing final confirmation; changing a confirmed promise uses existing scoped reconfirmation.

### Operator request summary and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Request summary: review every requirement and its validation at the final planning gate, and record the operator's Must, Should or Could assignment.
- Initial Must policy: seek a solution within scope, including unattended work. Present blocking issues to the operator, who may revise the priority.
- Initial Should policy: deliver unless a serious blocker would exceed the agreed constraints; the operator initially requested notice and approval for omission.
- Could policy: deliver low-cost improvements when compatible. The implementor may omit conflicting or disproportionately complex work and notify the operator.
- Review material impacts such as new tables, changes to existing features or UI, dependencies, authentication changes, and API or schema versions. Avoid routine permission prompts and unwarranted refusals.
- Epic interpretation (Should omission superseded by DEC-2 below): Must remains necessary for completion until the operator changes its
  importance; seek a solution and surface blockers rather than silently omit it. Should is planned
  work; a serious blocker that exceeds constraints can lead to skipping only with operator approval.
  Could permits an agent to skip conflicting or overly complex work with notification. None of these
  labels grants unlimited retries or authority to rewrite confirmed criteria.
- Scope/exception: review all requirements at final planning confirmation; later revisions use the
  existing affected-criteria flow. Structural examples are candidate constraint categories, not a
  blanket prohibition on those changes. Ordinary work within selected bounds remains delegated.

## Planning clarification, 2026-12-11

- Source: operator in this child's planning conversation.
- December 11 clarification: accept delayed status if real-time updates are optional. Confirm the simpler acceptable result so the agent does not build unnecessary infrastructure for a quality improvement.
- Disposition: the operator confirmed capturing acceptable simpler outcomes.
- Confirmed interpretation: distinguish the desired outcome from optional quality
  improvements and record acceptable simpler alternatives during planning. In the example, delayed
  operation status may be acceptable while realtime freshness is optional; the example does not
  establish a universal delay threshold or make status reporting a Must.
- Confirmed boundary: planner-added precision or implementation work is not operator intent.
  Surface consequential additions in the existing requirement review rather than silently making
  them binding. Execution may choose a confirmed simpler alternative without another prompt;
  weakening a confirmed minimum still uses scoped reconfirmation.
- Disposition: interpretation resolved in DEC-1 and included in final whole-plan confirmation.
  Execution admission remains separate.
- Coordination context: bda2c6's owner reports an aligned interview decision to clarify materially
  ambiguous tolerance before stricter design, pause only the affected execution tangent, and reuse
  confirmed discretion. That sibling's whole-plan confirmation remains pending; it owns runtime
  progress/value signals and intervention, not duplicate planning-policy implementation.

### Project-limit conflict clarification

- Source: operator in this child's planning conversation, 2026-12-11.
- Request summary: explain a dependency conflict, alternatives and rough implementation effort, ideally during planning. If a consequential tradeoff first appears during implementation, surface it rather than building a large substitute. The initial proposal applied this limit to unattended and factory execution as well.
- Historical rejected proposal: check proposed work against applicable project/plan limits during
  planning. If a material conflict or previously unconsidered tradeoff appears during implementation,
  stop the affected work and ask the operator with reasoning, alternatives and rough implementation
  estimates. Do not silently cross the limit or substitute a large bespoke implementation.
- Historical proposed scope: this operator-action boundary takes precedence over delegated unattended/factory
  discretion. Independent admitted work can continue; previously confirmed alternatives within
  selected limits need no repeated permission. An unavailable operator leaves affected work blocked.
- Interview question (subsequently resolved below): confirm or revise the scope and autonomy
  precedence above. No new runtime limiter, blanket library prohibition or sibling criterion follows
  from this pending interpretation.
- Operator disposition: "Revise this boundary"; the blanket material-conflict escalation proposal
  above was not confirmed.
- Revision request: avoid blanket escalation. The operator decides blocked Must cases, the orchestrator decides whether to escalate a Should case, and the implementor may resolve a Could case independently. The goal is to prevent wasted work without adding routine interruptions.
- Revised interpretation (subsequently resolved below): priority determines the decision owner for a consequential
  tradeoff: operator for Must, orchestrator for Should, implementor for Could. The purpose is to
  prevent waste rather than escalate each implementation question.
- Interview ambiguity (subsequently resolved in DEC-2): the epic required operator approval to skip Should. Resolve whether the
  orchestrator may now authorize a Should omission or only choose implementation alternatives and
  decide when to escalate. Also distinguish priority discretion from authority to change an explicit
  project/plan limit. No old promise is silently superseded by this pending revision.
- Operator resolution, 2026-12-11: "Orchestrator may skip a Should". DEC-2 supersedes the epic's
  operator-only Should omission rule for this child's proposed agreement. The selected option
  delegates evaluation of value, effort and constraints, reason recording and notification, with
  escalation when operator judgment is needed. It explicitly does not grant authority to override
  a project limit. This resolution was included in final whole-plan confirmation.
- Interview question (subsequently resolved in DEC-3): confirm the priority-aware boundary rule: a blocked Must needs operator input;
  Should/Could may take an agreed in-bounds alternative or be omitted by their respective decision
  owners without requesting a boundary exception. Actually changing an explicit limit needs the
  existing authorized change/reconfirmation path.
- Operator resolution, 2026-12-11: "Confirm priority-aware boundary". DEC-3 confirms that rule,
  replacing the rejected blanket-escalation proposal. The questions above are retained as the
  progression to DEC-2/DEC-3, not unresolved gates. Final whole-plan confirmation includes both.

### Completion clarification

- Source: operator in this child's planning conversation, 2026-12-11.
- Selection: permit completion with explicit omissions under the confirmed priority policy.
- Confirmed interpretation (DEC-4): authorized optional omissions can close a plan once required
  outcomes are met. The handback distinguishes implemented, acceptable alternative and skipped
  with reason. Skipped functionality is not represented as delivered or passing functional checks.

### Requirement priority assignment

- Source: operator in this child's planning conversation, 2026-12-11.
- Selection: assign Must to REQ-1 through REQ-6.
- This classifies this plan's six requirements. The Must/Should/Could behavior being implemented
  still includes all three priorities.

### Final planning confirmation

- Source: operator in this child's planning conversation, 2026-12-11.
- Disposition: the operator confirmed the reviewed plan.
- Scope: all six Must requirements and their validation, current design, risks and DEC-1 through
  DEC-5, including preserved legacy behavior and existing-record reuse.
- Authorized result: save the Git confirmation baseline and share the agreement with bda2c6.
  No implementation, publication, merge, deployment or sibling criteria changes were requested.

## Success signals

- A planning demonstration shows each candidate requirement with its validation method and an explicit
  operator priority, then reflects selected change limits in the implementor-facing plan.
- Execution consumers can distinguish a blocked Must awaiting operator input, a Should evaluated
  by the orchestrator (including authorized omission), and a Could skipped by the implementor;
  notification is not conflated with operator approval.
- A routine in-bounds edit proceeds without a new prompt. A blocked Must or proposed change to an
  explicit limit produces one focused operator decision while preserving admitted independent work;
  Should/Could may instead be omitted by the decision owner without requesting a boundary exception.

## Non-goals

- A second approval lifecycle, generic permission engine, or prompt for each file/tool/edit.
- Autonomous downgrade of Must or implementor-only omission of Should without the orchestrator's decision.
- Treating examples as global bans; overriding active project contracts from a plan implicitly.
- Owning the runaway-execution monitor or numeric resource limits; bda2c6 owns that review and fixes.

### Delegated discretion and deferred choices

- Confirmed epic cut: this child owns priorities and change limits together, using existing planning
  assets and confirmation rather than competing gates. No dependency on another child.
- Interface: CIP/protected agreement -> CI/autopilot implementor. Coordinate any shared files with
  bda2c6; this child defines the agreement, that child evaluates/enforces progress and escalation.
- Requirement scope: exhaustive final requirement presentation; visible validation technique;
  operator priority selection; explicit change-impact discussion; constraints reflected in the plan;
  priority-aware skip/escalation semantics. `/cip` assigns IDs and acceptance; the operator assigns priority.
- Value/effort tradeoffs use the operation-status example, confirmed acceptable alternatives, selected
  limits and priority-specific decision ownership (DEC-1 through DEC-3), not invented numeric caps.
  Materially ambiguous tolerance is clarified before developing the stricter design.
- DEC-1 through DEC-4 resolve the interview's tolerance, priority, limit-conflict and completion
  semantics. DEC-5 confirms reuse of existing project authority/protected assets, unchanged legacy
  behavior and existing execution records. All are included in final confirmation; each of the six
  requirements has the operator-assigned Must priority.
- Must recovery remains bounded by the current execution contract; changed recovery or cost rules
  need explicit confirmation in bda2c6, not an interpretation of "Must".

## Definition of done

- After implementation: demonstrate the final-review/revision flow and the
  priority outcomes above, preserve routine autonomy and current confirmation integrity, and update
  the owning planning/execution documentation. Execution admission remains separate from this plan.
