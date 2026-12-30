---
name: cip
description: 'Create Implementation Plan — discuss implementation approaches, confirm intent and criteria, then draft a vertical plan.'
argument-hint: 'Plan name or existing plan reference'
user-invocable: true
context: fork
---

# Create Implementation Plan

Bind `<cip-root>` to this loaded skill: `scripts` for helpers, `assets` for templates/aliases.
An explicit `/ws` handoff is draft context. Before planning, verify the current branch, worktree
path/session, and HEAD against the selected variant identity and prototype commit. If any identity
differs, stop for the operator to open the selected worktree or confirm a deliberate new starting
point; never silently copy, merge, or continue from another variant. Reconfirm intent and plan the
remaining production work through the normal process. A prototype, lightweight plan, comparison,
shortcuts, and checks are not confirmed criteria or completed plan steps; redesign is allowed.

Resolve/scaffold the plan with existing deterministic scripts. Discover prior work only from a filtered
index or explicit canonical IDs, then load at most three selected current Markdown artifacts through
`<cip-root>/scripts/Get-DirectPlanArtifactConsumerContext.ps1`. Prefer exact `-Section` or
`-DecisionId` for a known heading or decision. Keep confinement, secret
screening, accepted-only provenance, untrusted framing, and current intent/contracts above history.

## Discuss approaches before planning

Start new planning with an operator-visible approach discussion, not a detailed interview anchored
to one solution. Read [approach discussion](./assets/decision-protocol.md#approach-discussion-before-commitment),
intent alignment, planning agreement, and language confirmation in
[`./assets/decision-protocol.md`](./assets/decision-protocol.md). Open its other sections only when
their route is used. Ground the goal and relevant code first; ask only a missing question needed
to make the alternatives useful, then present the lightweight RFC material in the conversation.
Compare two or three materially different feasible approaches, including the smallest useful change.
Explain if only one is viable; do not manufacture alternatives. Show limitations, drawbacks, change
size, estimated AI usage and complexity, plus relevant API/entity/UI sketches and diagrams.
Elicit what the operator likes, dislikes or wants changed; revise the comparison before narrowing.
Do not draft detailed requirements or implementation steps until the operator selects a direction
or explicitly delegates that choice within stated bounds. Reuse an explicit current selection,
including a verified `/ws` handoff, rather than restarting an already settled comparison.

This is discussion, not prototype implementation: `/ws` remains optional for runnable PoCs.
Reuse `assets/design.md` as the evolving RFC, not a new artifact, stage or approval lifecycle.
On existing-plan visits resume unresolved discussion; scoped replanning discusses only affected
choices and preserves unrelated confirmed criteria.

Use the protocol's rendered Markdown question format
for every operator question, including review selections and final confirmation; keep input-tool text
to the short question and option labels rather than the full brief. Do not draft an unconfirmed absolute
or an unobservable fuzzy requirement. Catch consequential interpretation ambiguity before drafting.
Retain a sanitized summary of the operator's request separately from confirmed interpretation
in the existing intent asset. Preserve the operator's original meaning and intent when paraphrasing.
Reconcile relevant historical intent without giving it veto power.
Reuse `assets/design.md` as the operator-readable lightweight RFC; do not add a parallel authority.

Capture the needed outcome, optional quality improvements and acceptable simpler alternatives before
developing a stricter design. Follow the planning agreement section of the same decision protocol:
clarify materially ambiguous tolerance once, reuse confirmed tolerance, and identify consequential
planner-added precision instead of treating it as operator intent. Check relevant proposed change
impacts against sourced project limits and operator-selected plan bounds, not a blanket list of bans.

On an existing-plan visit, read material follow-ups using the protocol's
[planning follow-ups](./assets/decision-protocol.md#planning-follow-ups-across-visits) guidance.
Keep the request summary, interpretation, pending question and later disposition distinguishable in the
existing assets/capture path. Resolve the question in its owning planning conversation; a recap or
details-only answer never becomes effective criteria or advances a checklist. A changed confirmed
promise stops for scoped reconfirmation, not an edit justified by the capture.

Before draft review, inventory plan-level estimates in the existing RFC (`assets/design.md`).
Use a rounded low-high AI-credit range instead of human implementation hours/days, with confidence
and assumptions. Apply the same estimate to approach comparisons and library tradeoffs. Preserve
historical estimates as history; do not silently rewrite confirmed assets or convert days into credits.
Complexity remains a separate 1-10 score with rationale for integration uncertainty, dependencies or
unfamiliar behavior. Small implementation work can still have high complexity.

Estimate remaining implementation, orchestration, verification, reviews and likely fix/retry passes;
exclude planning already spent and state any other exclusions. Resolve the configured model mix
without changing it. Estimate billable input, cached input, cache-write and output tokens for low/high
scenarios, then sum each category's tokens times its applicable model/tier rate and convert to credits.
Cite the pricing source/date and conversion used; do not hardcode a lasting rate or infer billed
tokens from file count, context capacity or a fixed reasoning-effort multiplier. Explain the main
range drivers, such as context reuse, reasoning, integration uncertainty and rework. Round broadly,
not to decimal credits. Without calibration, label it an order-of-magnitude estimate with low confidence.
If model/rate or usage assumptions have no defensible basis, report the credit estimate as unknown
and name the missing basis rather than inventing a number; estimation never blocks planning.

When comparable completed-run costs are already available, use their observed coverage and model mix
to calibrate the range. Reuse existing `assets/ai-credits.json` ledgers; missing usage is unknown, not
zero, and do not double-count nested usage. Do not add a ledger, telemetry collector, historical scan
or forecasting subsystem for planning. Keep estimates as advisory planning prose, not measured spend,
spending caps, model settings, runtime budgets or admission gates. Existing step sizes and the
decision-option `effort: <1-10>` score retain their meanings; model reasoning effort remains separate.

For example, a draft involving a small adapter and an uncertain external integration can say:

```markdown
## Planning estimates

**Estimated AI usage:** roughly 500-2,000 credits, low confidence. Illustrative only, not a calculated
quote for this adapter. Assumes the configured implementation model, one review pass, focused fixtures
and limited rework. Includes implementation, orchestration and verification; excludes planning already
spent. An actual estimate must cite its pricing source/date, model assumptions and token-scenario or
comparable-run basis. Without calibration, this is an order-of-magnitude estimate, not a spending cap.

**Complexity:** 7/10. The code is small, but the external service's retry semantics and failure mapping
remain uncertain; integration investigation may change the credit estimate.
```

For unattended or issue delivery, use [the opt-in agreement](./assets/decision-protocol.md#opt-in-unattended-delivery) only when selected.

Single PR is the default. When review layers are requested, confirm vertical outcomes, slice membership,
true parent/base, per-layer proof and the one whole-plan review boundary in the existing protected
decisions asset; use the `review-layers` declaration in
[`./assets/decision-protocol.md`](./assets/decision-protocol.md). Never infer a PR per worker/checklist
step. Planning does not grant publication, restack, merge or deployment.

Plan publication is request-triggered only. An unrequested or declined plan PR does not block `/ci`.
For an explicit request, follow
[requested plan publication](./assets/decision-protocol.md#requested-plan-publication).

For new or changed module/integration boundaries, sketch calls/data and caller success/failure in the
design: caller, owner, shape, failure, acceptance and hidden complexity. Link binding promises to
protected requirements or decisions; the sketch grants no approval. Prefer deep modules; delegate
private choices. For internal-only work state "No caller-visible boundary change" and why; invent no
contract, mandatory file or schema.

Confirm intent; draft directly with zero delegates. Resolve
[`model-aliases.psd1`](./assets/model-aliases.psd1) before host requests.
A concrete unresolved design/acceptance choice permits one combined `primary-model-mid` call
(`secondary-model-mid` replacement). Use `primary-model-high` only for cross-subsystem work
unresolved after evidence-backed standard work; one `secondary-model-high` pass only for a named
high-risk independent concern.
No automatic Judge or unchanged-scope rerun. Deterministic evidence judges. Calls/retries/replacements
count toward the three-call ceiling; a fourth requires a new operator decision. Prompts target 400 words,
narrow before 800. Direct risk-selected DR only for concrete unresolved design risk; no scheduler
or fixed matrix. Two observable no-progress checks permit one same-agent redirect and at most one
replacement. Elapsed agent time never cancels work; deterministic command timeouts remain.

Read [native task retention](./assets/model-aliases.psd1) before dispatch.

Resolve both aliases to exact host IDs; equal bindings are not availability fallbacks.
If the requested model is unavailable, stop that call visibly; never retry it through another alias.
An unavailable optional review is not itself a planning gate.
Independent review means a fresh context, not model diversity.

## Progress and validation

Read [workflow guidance](./assets/workflow-guidance.md) for observable progress and validation budgets.

Draft MVP-first vertical steps. Make the first runnable, usable end-to-end behavior in a permitted
environment the default acceptance boundary for the first implementation step, with one observable
success. Meeting that boundary completes the slice, not the whole plan. Put only work necessary for that
behavior inside the step; do not make inventories, qualification, general frameworks, comprehensive
tests or safety hardening separate prerequisites by default. Defer those to later slices unless the
first behavior truly cannot run safely without them or the operator explicitly requires them first.
Preserve explicit safety boundaries and effect permissions. If no runnable behavior is feasible, state the
concrete blocker and make the first step the smallest action that removes it; do not create a chain of
speculative prerequisites. Give that slice a distinct requirement and narrow proof where needed so
later scope cannot accidentally become its acceptance gate. Later slices meet the full approved outcome;
the first demo adds no approval gate.

End the plan at the usable outcome and one focused way to demonstrate each confirmed requirement.
Don't add a separate readiness check unless it proves a named condition for the requested outcome.
For example, prove local behavior locally; require a live host walkthrough only when live host
behavior is part of the promise. Keep required review and human action in the slice they gate,
not in a default closeout phase.

Review the draft directly against operator intent and the first usable slice. An independent
pre-confirmation review is optional: select it only for a named consequential design risk that direct
inspection cannot resolve or when the operator requests it. Follow
[`./assets/pre-confirmation-review.md`](./assets/pre-confirmation-review.md) only when selected.
Do not require full-plan scope accounting, a second applicability pass or a clean review to confirm.
Report an unavailable or incomplete optional review honestly, without making it a new gate; unresolved
material decisions still require the operator's choice.

For initial planning, confirm the current intent, requirements, risks, and decisions together. Persist
the existing planning-confirmed marker only after that confirmation. Present every REQ ID with its
outcome, acceptable alternatives, validation technique and explicit operator-assigned Must/Should/Could
priority in this final review; identify planner-added requirements and show selected limits and sources.
Missing or ambiguous priority, unresolved tolerance and details-only answers keep affected confirmation
pending. Revise the existing protected assets and return to the same final confirmation, not a second
approval lifecycle. Existing confirmed plans without this agreement retain their semantics: no inferred
priorities, omission authority or forced migration; adopt it only in new planning or scoped replanning.
Show changed caller-visible
promises and their criterion references in this same final confirmation, not a second approval gate.
A later material deviation reopens only the affected promise/criteria through scoped `/cip`
reconfirmation and its confirmation commit; unchanged boundaries need no re-pin.

After committing and verifying a successful confirmation, the owning local Copilot App session
offers the confirmed plan to the installed `planning-execution-canvas`. Only if its declared
open input supports `autoOpen`, call `open_canvas` with `{root, planId, autoOpen: true, workflow: "cip"}` using
the current verified worktree root and canonical plan ID, and `instanceId: skalary-plan-<planId>`.
The provider enforces the personal preference and keeps the plan selector. An absent, disabled,
unsupported or failed canvas does not block the confirmation; do not install or retry it.

Typed evidence remains exactly
`test:`, `file:`, and `review:`. Retain script-owned validation/stage mutations.
Record consequential edge cases as requirements or risks; defer the rest without expanding the
first slice. Give each nontrivial AI step a compact details block naming its outcome, likely touchpoints, constraints, and
verification. For uncertain or high-risk work, name the concrete condition that stops execution and
escalates rather than asking the implementation model to infer it. Any later criteria correction returns
to the affected confirmation rather than weakening it. For scoped replanning, show only the affected
promise, the original user outcome, the proposed simpler minimum and what remains deferred; confirm
that change once, refresh the marker using the existing stage helper, and commit the revised baseline.
Do not repeat the whole-plan interview or optional review. Preserve completed work and unrelated
confirmed criteria.
