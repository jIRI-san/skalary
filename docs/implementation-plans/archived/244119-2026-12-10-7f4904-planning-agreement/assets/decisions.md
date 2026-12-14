# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- Epic decision, 2026-12-10: operator confirmed the five-child cut in 244119 - skill-evolution.
  This child combines priority/validation presentation and change constraints in the existing final
  planning agreement. It has no sibling prerequisite.
- Preserve the operator's Must/Should/Could meanings in intent. Constraint examples are topics for
  selection, not automatic prohibitions. No permission engine or per-edit approval is selected.
- Whole-plan confirmation received on 2026-12-11. Operator-assigned priorities are Must for REQ-1
  through REQ-6; see intent for source wording. The epic cut alone was not implementation approval.

## DEC-1: Capture acceptable outcomes before stricter design

- Interview interpretation and whole plan confirmed by the operator on 2026-12-11.
- When a request includes an optional preference, planning distinguishes the desired outcome,
  acceptable simpler result and operator-assigned priority. It exposes consequential planner-added
  strictness rather than treating that strictness as operator intent.
- Operation-status example: delayed information may be acceptable while realtime freshness is
  optional. This establishes neither a universal delay threshold nor a mandatory status feature.
- Implementation can choose a confirmed simpler alternative without another prompt. It cannot
  weaken a confirmed minimum without existing scoped reconfirmation.
- Source wording and answer are retained separately in `intent.md`. Requirement IDs and their
  priorities were included in the final agreement; execution admission remains separate.

## DEC-2: Orchestrator owns Should omission

- Operator selected "Orchestrator may skip a Should" and confirmed the whole plan on 2026-12-11.
- The orchestrator evaluates value, effort and constraints, may decide to skip a Should, records
  its reason and notifies the operator. It asks the operator when the tradeoff needs their judgment.
- This explicitly supersedes the inherited epic interpretation that every Should omission requires
  operator approval. Preserve the earlier wording as provenance, not as the current proposed rule.
- The selection does not authorize overriding an explicit project limit. DEC-3 resolves the
  priority-aware handling of such limits.
- Must remains operator-owned for omission/downgrade; Could remains implementor-owned within
  delegated discretion. No additional reviewer or permission lifecycle is selected.

## DEC-3: Priority-aware handling of explicit limits

- Operator selected "Confirm priority-aware boundary" and confirmed the whole plan on 2026-12-11.
- Check proposed work for conflicts during planning. If a requirement cannot reasonably fit an
  explicit project/plan limit, Must asks the operator with alternatives and rough effort; Should
  goes to the existing orchestrator to choose an acceptable alternative, omit with a reason or ask;
  Could permits the implementor to choose an acceptable alternative or omit with a reason.
- Omitting optional work does not require a boundary exception. Actually changing an explicit
  limit still requires authorization through its existing owning change/reconfirmation process.
- Apply this rule to conflicts discovered during implementation as well, including unattended and
  factory-loop work. Do not silently build a large substitute to avoid a decision.
- Routine in-bounds work and confirmed alternatives need no repeated permission. An operator-owned
  action remains blocked when the operator is unavailable; independent admitted work can continue.
- This replaces the unconfirmed blanket-escalation proposal in `intent.md`, not any higher-priority
  instruction or separately owned project contract. No runtime enforcement design is approved here.

## DEC-4: Completion can include explicit authorized omissions

- Operator selected "Finish with explicit omissions (Recommended)" and confirmed the whole plan
  on 2026-12-11.
- A plan can finish when required outcomes are met and remaining omissions are authorized by
  the confirmed priority-specific owner. The handback separates implemented, acceptable alternative,
  and skipped with reason. Skipped functionality is not reported as tested or delivered.
- An omission cannot satisfy a dependent requirement that needs the omitted behavior. Re-evaluate
  that dependency against the confirmed acceptable alternatives; unresolved required outcomes
  stay blocked. Missing evidence is not an authorized omission.

## DEC-5: Reuse existing authority and records

- Included in the operator's final whole-plan confirmation on 2026-12-11.

- Project instructions/contracts retain their existing owners. Planning records applicable limits,
  their sources and selected plan-local bounds in protected decisions; requirement-specific
  alternatives and priorities stay in protected requirements. No new project policy file or engine.
- An explicit feature request prompts a focused consistency check when it conflicts with a limit;
  it does not silently amend that limit. An informed explicit operator decision can resolve the
  affected choice through the existing process; do not ask again for the same permission.
- Existing confirmed plans without this agreement retain their current semantics. Do not assign
  missing priorities, grant omission authority, rewrite criteria or require mass migration.
  Adopt the agreement during new planning or explicit scoped replanning.
- Reuse the execution route's existing decision/capture and handback record for disposition:
  requirement/step, outcome, deciding role, basis and consequence. Do not add a competing ledger.
  Keep the original confirmed criteria unchanged when exercising an already authorized branch.
- The new agreement requires each optional outcome to expose its authorized omission/alternative
  branch at confirmation. Narrowly integrate those branches with current completion/evidence owners;
  retain the distinction between resolved work and delivered functionality.
- This child owns the agreement and its minimal consumer/disposition integration. bda2c6 owns
  progress/value observation, recovery and intervention; coordinate shared files before execution.
  New recovery limits, generic runtime monitoring and resource caps are outside this plan.
