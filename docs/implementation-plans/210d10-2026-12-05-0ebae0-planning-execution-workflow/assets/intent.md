# Intent

## Goal

Make planning and execution easier to follow: separate a published plan from implementation,
retain material follow-ups, make estimates and progress usable, keep acceptance proof focused, and
preserve work when an approach proves infeasible.

## Desired outcome

An operator can review a plan on its own, understand the current plan and run from existing records,
and distinguish a recoverable execution stop from completed work. The canvas child can consume those
records without becoming an owner.

### Selected operator wording and confirmed interpretation

- Source/date: [Epic 210d10, Goal and Decomposition notes](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md),
  operator notes December 3–4 and request December 5, 2026; approved epic inherited at
  `fbdca837f29d0807e2e7a06a5dd19f416ac50604`.
- Selected operator wording recorded in the epic: “go through all the changes mentioned in the document and prepare a implemenatation plna for them”
- Confirmed epic interpretation carried here: plan one independent workflow child, identify current
  behavior first and address gaps. Preserve approved outcomes, record infeasibility and pause only
  affected work/dependents for material changes. The canvas is the only declared dependent.
- Original scope/exception at planning confirmation: this child was planning-only, including its
  planning-owned read-only pre-confirmation protocol. Implementation and implementation-worker
  dispatch were outside that original authorization.
- Later direct user request, 2026-12-05 (relayed by the parent): authorize an unattended in-context
  `/ci` run for local implementation, under the proposed DEC-7. This is a separate run
  authorization, not a change to the product goal, REQ-1–REQ-9, or caller-visible promises.
  Child/worker publication, push and merge remain outside the run; the later parent-controlled merge
  of a fully finished source branch to `main` is separate and was directly delegated to the parent.
  Human checklist steps, live/provider qualification, credential changes or bypass, deployment, issue
  close, and material intent/acceptance/scope changes remain gated. The existing authenticated
  Copilot runtime required for the admitted `/ci` mode may be used without changing or exporting
  credentials.
  The scope amendment was accepted through the normal `/cip` final-confirmation input gate by the
  coordinating parent under delegated coordination; this is not a claim of personal user
  confirmation. Execution remains bound to the committed baseline and its normal check.
- Follow-up, December 5, 2026, operator selection relayed by the parent: plan publication is
  request-triggered only. No automatic offer, new publication authority or remote review/merge
  prerequisite for `/ci`. See DEC-1.
- Follow-up, December 5, 2026, operator-confirmed interpretation: whenever Skalary generates a
  human-facing plan reference in conversation, handoffs, logs, documentation or UI, include the
  six-character canonical plan ID and readable slug every time, e.g.
  `0ebae0 — planning-execution-workflow`. This identifies a plan, not a commit SHA or confirmation
  digest. Machine identifiers, command arguments and dependency markers keep their existing formats;
  `/ci` continues to accept an ID-only argument. See REQ-9 and DEC-6.

## Success signals

- An isolated plan review diff and later implementation diff can be shown from actual local refs.
- On resume, an operator can distinguish a question, its disposition and the approved choice;
  neither a session status nor a recovery ref completes a step.
- The smallest proof maps to each criterion and reported elapsed time includes setup and waits.
- Human-facing plan references pair the canonical plan ID with its readable slug; machine references
  retain their existing contract.

## Non-goals

- No new runtime gate, approval store, publishing provider, state schema, orchestration service,
  status poller, canvas implementation, or live provider qualification.
- No automatic remote review/merge prerequisite, provider publication from planning itself, or
  changes to default implementation PR count, review layers, model routing or command timeouts.
- No transcript archive/search, retroactive logging requirement for existing plans, or replacement
  of current typed evidence and Git criteria baseline.

### Delegated discretion and deferred choices

- During drafting: local inventory, touchpoints/proofs and this child's draft assets. For future
  implementation, local wording and proof selection stay within confirmed promises; no discretion
  for publication, human gates, source acceptance or changed outcomes.
- The later `/ci` run's bounded reversible implementation discretion is governed by DEC-7; it does
  not alter the original planning confirmation or any product promise.
- DEC-1 records an explicit operator selection, not a recommendation or inferred consent.
- DEC-2–DEC-6 are operator-confirmed. If implementation cannot establish ownership or match state
  from existing sources, report the missing part instead of adding authority.

## Definition of done

- Operator-confirmed plan criteria remain bound to the committed planning-confirmed baseline.
  The completed pre-confirmation review is advisory and supplies no independent approval.
- Future implementation: confirmed acceptance cases pass on the authorized source, related
  planning/execution guidance is current, and the canvas child receives the confirmed read contract.
