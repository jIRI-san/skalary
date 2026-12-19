---
name: cep
description: 'Create Epic Plan — confirm an epic cut and scaffold independently executable child plans.'
argument-hint: 'Epic goal or existing epic reference'
user-invocable: true
context: fork
---

# Create Epic Plan

Bind `<cep-root>` to this loaded skill's native base. Own helpers are `<cep-root>/scripts`;
shared assets live in its native sibling `../cip/assets`. Missing assets stop, never use consumer copies.

Keep the epic an index of independently executable sibling plans. Discover prior work only through a
filtered index or explicit IDs; load at most three selected current Markdown artifacts through
`<cep-root>/scripts/Get-DirectPlanArtifactConsumerContext.ps1`. Prefer exact `-Section` or
`-DecisionId` for a known heading or decision. Preserve confinement, secret
screening, untrusted framing, accepted-only provenance, and current-intent/contract precedence.

Before drafting, read the intent and language sections of
`<cep-root>/../cip/assets/decision-protocol.md`; load other sections only as needed. It defines
host-equivalent complex choices and the
absolute/fuzzy language confirmation gate. Do not draft an unconfirmed absolute or an unobservable fuzzy
requirement. Catch consequential interpretation ambiguity before decomposition. Capture epic intent in
the existing `epic.md` Goal and Decomposition notes, and reconcile relevant plan/epic history through the
bounded filtered index and reader. A child `/cip` carries only a sanitized summary of relevant inherited
intent with non-sensitive provenance.

Read [native task retention](../cip/assets/model-aliases.psd1) before dispatch.

After intent confirmation, decompose directly with zero delegated calls. Resolve aliases through
[`model-aliases.psd1`](../cip/assets/model-aliases.psd1) before passing a host model. If a concrete unresolved
choice spans design and acceptance criteria, use one combined `primary-model-mid` design-and-requirements
call; `secondary-model-mid` is its replacement. Use `primary-model-high` only for cross-subsystem work still
unresolved after evidence-backed standard work, and one `secondary-model-high` pass only for a named
high-risk independent concern. No
automatic Judge or unchanged-scope rerun exists: deterministic evidence is the normal judge. Every call,
retry, and replacement counts toward a three-call ceiling; a fourth requires a new operator decision.
Delegated prompts target 400 words and must be narrowed before 800.
Use one direct risk-selected DR only when a concrete unresolved design risk remains; no scheduler or
fixed matrix. Apply the two-check progress rule to observable background calls and stop visibly after
one redirect and at most one replacement. Never cancel for elapsed agent time; deterministic command
timeouts remain.

Confirm the accepted epic cut before scaffolding. For every child, state its owned outcome, non-goals,
interface boundaries, and dependency rationale. Route each discovered edge case into preliminary intent
as a requirement candidate, risk, or explicit non-goal rather than leaving it implicit. Child decisions
and references remain explicit; do not duplicate detailed implementation instructions at epic level.
The later `/cip` confirmation owns each child's current intent, requirements, risks, and decisions.

With the installed `New-Epic.ps1`, scaffold with `-Title` and `-Slug`, then attach any existing
child with `-Epic` and `-ChildPlan` in a separate call. The scaffold call does not accept children.

For code-backed cuts, use available, permitted definition/implementation lookup to locate owners;
otherwise inspect scoped entrypoints and callers. Record unverified dependencies instead of inferring
independence from missing text hits. Source evidence informs the cut; it does not approve it.
