---
name: cip
description: 'Create Implementation Plan — confirm criteria and draft an implementation-ready vertical plan.'
argument-hint: 'Plan name or existing plan reference'
user-invocable: true
context: fork
---

# Create Implementation Plan

For the exact standalone request `benchmark-canary:skill-cip`, return only `skalary-canary:42d214b286930a83`
(or `unavailable` if you cannot), then stop without reading files or calling tools. Rotate the marker when relevant instructions change.

**VS Code Fusion (best effort)**

In VS Code only, recommend Routine/low: Fusion Standard; Standard/mid: Fusion High;
Deep/high: Fusion High; Independent/high: Fusion High. Levels refer to the existing role aliases,
not reasoning effort. Manual Copilot UI selection is a fallback when needed, not a prerequisite.
Instructions and UI selection do not prove the effective tier, delegated inheritance, or provider
fallback; these remain unknown without runtime evidence. Existing direct Sol alias bindings can
take precedence. Preserve agent `model`, `reasoning-effort`, and `context` fields, including absence;
do not infer per-step effort or add an unqualified machine binding. Do not recommend Fusion Max.
This guidance does not change CLI, App, Autopilot launcher, or Waza routing.

Bind `<cip-root>` to this loaded skill: `scripts` for helpers, `assets` for templates/aliases.
For project sources, follow CI's `assets/app-coordinator.md` before work/dispatch/resume. DEC-16's
**Descriptive project sources** route carries `BenchmarkCandidate` and its independent expected
binding through measured planning/resume; candidate paths are inputs, not loading evidence, and
strict-route proof requirements do not apply. `BenchmarkSource` retains its separate qualification.
For DEC-16, resolve the candidate project's CI-root-relative `scripts/CiCoordination.psm1` and
`scripts/CoordinationJournal.psm1` from the declared candidate project paths. Use candidate
`Get-CiModelRequest -ExpectedBenchmarkCandidate <original>` for measured requests; do not resolve
candidate-aware parameters from the installed native helper. For native-source
`BenchmarkModel` (`gpt-6.1-sol`/`gpt-6.2-sol`), use `Get-CiModelRequest -ExpectedBenchmarkModel`
per that guide, retaining source/model expectations, role settings and separate grader exclusion.

An explicit `/ws` handoff is draft context. Before planning, verify the current branch, worktree
path/session, and HEAD against the selected variant identity and prototype commit. If any identity
differs, stop for the operator to open the selected worktree or confirm a deliberate new starting
point; never silently copy, merge, or continue from another variant. Reconfirm intent and plan the
remaining production work through the normal process. A prototype, lightweight plan, comparison,
shortcuts, and checks are not confirmed criteria or completed plan steps; redesign is allowed.

Resolve/scaffold the plan with existing deterministic scripts. Discover prior work only from a filtered
index or explicit canonical IDs, then load at most three selected current Markdown artifacts through
`<cip-root>/scripts/Get-DirectPlanArtifactConsumerContext.ps1`. Keep confinement, secret
screening, accepted-only provenance, untrusted framing, and current intent/contracts above history.

Before drafting, follow
[`./assets/decision-protocol.md`](./assets/decision-protocol.md). It defines host-equivalent complex
choices and the absolute/fuzzy language confirmation gate. Use its rendered Markdown question format
for every operator question, including review selections and final confirmation; keep input-tool text
to the short question and option labels rather than the full brief. Do not draft an unconfirmed absolute
or an unobservable fuzzy requirement. Catch consequential interpretation ambiguity before drafting, retain
selected operator wording separately from confirmed interpretation in the existing intent asset, and reconcile
relevant historical intent without giving it veto power. Reuse `assets/design.md` as the operator-readable
lightweight RFC; do not add a parallel authority.

Capture the needed outcome, optional quality improvements and acceptable simpler alternatives before
developing a stricter design. Follow the planning agreement section of the same decision protocol:
clarify materially ambiguous tolerance once, reuse confirmed tolerance, and identify consequential
planner-added precision instead of treating it as operator intent. Check relevant proposed change
impacts against sourced project limits and operator-selected plan bounds, not a blanket list of bans.

On an existing-plan visit, read material follow-ups using the protocol's
[planning follow-ups](./assets/decision-protocol.md#planning-follow-ups-across-visits) guidance.
Keep source wording, interpretation, pending question and later disposition distinguishable in the
existing assets/capture path. Resolve the question in its owning planning conversation; a recap or
details-only answer never becomes effective criteria or advances a checklist. A changed confirmed
promise stops for scoped reconfirmation, not an edit justified by the capture.

Before draft review, inventory plan-level estimates in the existing RFC (`assets/design.md`).
Preserve each existing estimate; add only a missing rough implementation effort or missing complexity
estimate. Effort is an implementation time range with assumptions and rationale; complexity is a
separate 1-10 score with rationale for integration uncertainty, dependencies or unfamiliar behavior.
Small implementation work can still have high complexity. Keep both as planning prose, not measured
or observed duration, model settings, runtime budgets or admission gates. Existing step sizes and
decision-option estimates retain their meanings; model reasoning effort remains separate.

For example, a draft involving a small adapter and an uncertain external integration can say:

```markdown
## Planning estimates

**Rough implementation effort:** 2-4 hours. Assumes the existing adapter and focused fixtures can be
reused; the change is local and needs no migration. This is a planning estimate, not measured duration.

**Complexity:** 7/10. The code is small, but the external service's retry semantics and failure mapping
remain uncertain; integration investigation may change the effort estimate.
```

When unattended delivery is requested, include its finish (`local-work` or an explicitly admitted
unmerged PR), delegated reversible choices and human-only boundaries in a protected `DEC-N` in
`assets/decisions.md`, within the normal final confirmation. Name material resolve-or-stop conditions;
unaffected independent work may continue. No routine prompts, ticket prose, details request or
planning confirmation grants publication, merge, deploy, issue-close or human-step authority.
For opt-in issue admission, include exactly one fenced `unattended-agreement` block containing JSON
with `Decision`, `Finish`, `Delegated` and `HumanOnly` fields in that protected asset, for example:

```unattended-agreement
{"Decision":"DEC-2","Finish":"local-work","Delegated":["reversible implementation choices"],"HumanOnly":["merge","deploy","issue-close","human-steps","publication"]}
```

The admitted declaration must match the confirmed field values and ordered lists exactly; a decision
ID or prose alone is not machine-verifiable agreement. Existing non-issue plans need no new block.
After the confirmation commit exists, an explicitly selected GitHub issue may hold one immutable
plan permalink. Fresh issue admission starts at that exact clean commit, not a later product revision.
Ordinary `/ci` verifies that pointer against Git and records consequential assumptions,
rationale, consequences, demonstrated results and blockers for the operator's return.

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
A concrete unresolved design/acceptance choice permits one combined `primary-model-mid`/high call
(`secondary-model-mid` replacement). Use `primary-model-high`/high only for cross-subsystem work
unresolved after evidence-backed standard work; one `secondary-model-high`/high pass only for a named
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

End the plan at the agreed usable outcome and its focused evidence. Include review, qualification,
publication, or a human delivery step only when it serves a named risk, confirmed outcome, or explicit
request. Don't add a default closeout phase for archive, compaction, or checking other checks.
Name any required human action in the slice it gates.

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
