# Intent

Preliminary context from confirmed epic 244119 - skill-evolution. This is not child planning
confirmation. `/cip` owns the current requirements, acceptance, priorities and remaining decisions.

## Goal

Make the final planning agreement explicit about requirement priority, validation and permitted
changes, without adding routine permission prompts.

## Desired outcome

At the end of planning, the operator sees every requirement, how it will be validated and its
Must/Should/Could classification. The planner also exposes the key proposed changes so the operator
can impose relevant project/plan bounds and have the plan revised into clear implementor instructions.
Use the existing final confirmation; changing a confirmed promise uses existing scoped reconfirmation.

### Selected operator wording and confirmed interpretation

- Source/date: operator, Skill evolution epic conversation, 2026-12-10; epic Goal and Decomposition notes.
- Operator wording: "Each req needs to be presented at the end of planning, it's validation technique described and operator says if it is a must, should or could kind of req"
- Operator wording: "must -- this is requirement which absolutelly must be present at the end. if it faces some blockers, they must be presented to user, who can reduce the req importance, but the primary goal is to find a solution to the problem, mainly in unattendended mode"
- Operator wording: "should -- we should implement this unless there is serioud blocker which would take the implementation out of defined constraints. user must be notified and approve skipping of the req."
- Operator wording: "could -- if it is easy, do it. if it would collide with other things and/or would require some overly complicated solution to achieve, inform user and you can make independent decision to skip the req"
- Operator wording: "adding new db table, changing ui of existing feature or affecting such feature, introducing new library, removing authentication or changing authentication, adding version of schema or api, things like this."
- Operator wording: "this must not be obtrusive or annoying in asking for too many permissions, refusing act on operators requests etc. we need a balance here."
- Confirmed interpretation: Must remains necessary for completion until the operator changes its
  importance; seek a solution and surface blockers rather than silently omit it. Should is planned
  work; a serious blocker that exceeds constraints can lead to skipping only with operator approval.
  Could permits an agent to skip conflicting or overly complex work with notification. None of these
  labels grants unlimited retries or authority to rewrite confirmed criteria.
- Scope/exception: review all requirements at final planning confirmation; later revisions use the
  existing affected-criteria flow. Structural examples are candidate constraint categories, not a
  blanket prohibition on those changes. Ordinary work within selected bounds remains delegated.

## Success signals

- A planning demonstration shows each candidate requirement with its validation method and an explicit
  operator priority, then reflects selected change limits in the implementor-facing plan.
- Execution consumers can distinguish a blocked Must, a Should awaiting skip approval, and a Could
  skipped within delegated discretion; notification is not conflated with approval.
- A routine in-bounds edit proceeds without a new prompt; a necessary unapproved boundary crossing
  produces one focused decision while preserving already admitted independent work.

## Non-goals

- A second approval lifecycle, generic permission engine, or prompt for each file/tool/edit.
- Autonomous downgrade of Must or omission of Should without approval.
- Treating examples as global bans; overriding active project contracts from a plan implicitly.
- Owning the runaway-execution monitor or numeric resource limits; bda2c6 owns that review and fixes.

### Delegated discretion and deferred choices

- Confirmed epic cut: this child owns priorities and change limits together, using existing planning
  assets and confirmation rather than competing gates. No dependency on another child.
- Interface: CIP/protected agreement -> CI/autopilot implementor. Coordinate any shared files with
  bda2c6; this child defines the agreement, that child evaluates/enforces progress and escalation.
- Requirement candidates: exhaustive final requirement presentation; visible validation technique;
  operator priority selection; explicit change-impact discussion; constraints reflected in the plan;
  priority-aware skip/escalation semantics. `/cip` assigns IDs, acceptance and priorities.
- Risks: "easy", "overly complicated", "serious" and "significant" are not yet observable criteria.
  `/cip` confirms examples or bounds before drafting binding requirements; do not invent thresholds.
- Deferred choices, owner `/cip`: project/plan constraint authority and storage, treatment of an
  explicit operator request to change a bound, legacy unclassified requirements, and representation
  of an authorized skip without pretending it was implemented.
- Must recovery remains bounded by the current execution contract; changed recovery or cost rules
  need explicit confirmation in bda2c6, not an interpretation of "Must".

## Definition of done

- After child confirmation and implementation: demonstrate the final-review/revision flow and the
  priority outcomes above, preserve routine autonomy and current confirmation integrity, and update
  the owning planning/execution documentation. No implementation is authorized by this scaffold.
