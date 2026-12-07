# Planning and execution workflow guidance

## Observable progress updates

When coordinating or observing child sessions or subagents, report a consequential observed
transition at the next permitted coordination response point: actual start, substantive progress,
actionable blocker/changed next action, or owner-accepted completion. Name the step/role, observed
fact and next action or actor briefly; coalesce related changes and suppress duplicates.
Unchanged observations, elapsed time and source churn alone trigger no update and prove no
completion. Distinguish source activity from proof, and proof or a worker return from owner acceptance.
For an opaque synchronous blocking call, report only actual dispatch/return; internal state during
the interval is unavailable. Add no timer, polling, cancellation, extra delegate or claim about
opaque internals. Preserve existing role budgets, wait/redirect behavior, deterministic command
deadlines, worker authority and human gates.

## Consequential follow-ups and infeasible approaches (`/ci`)

Inventory the route's existing record before retaining a consequential clarification, decision or
open action. Ordinary App choices use `assets/unattended-decissions.md`; selected-issue choices use
`Add-CiIssueDecision` and `Get-CiIssueHandback`, not both. Container events use the existing owner
journal. Where no matching structured record exists, retain bounded context in the existing plan
capture/handoff, not a new journal or schema. Workers return that context to their owner, never
write its journal. Confine and secret-screen retained text; omit transcripts and sensitive content.
Name criterion/step, observed basis, decision or open action, owning gate and consequence. A fresh
handoff reads that record alongside current criteria/source; it is context, not effective criteria,
current proof or permission. Details-only and ambiguous answers leave the original action open.

When an approach is infeasible, record the attempted approach, concrete failed constraint/check,
affected step and dependency IDs, accepted versus recoverable-only refs, and what remains usable.
Missing refs or checks stay explicitly unavailable. Demonstrate a substitute's alignment with the
confirmed outcome, acceptance, caller promise and delegated scope before proceeding; then require
current exact-source acceptance through the existing owner. No silent substitution, weaker acceptance
or synthetic recovery. Useful partial work without that proof remains recoverable only, not complete.
If alignment cannot be shown or a promise changes, preserve work and leave affected steps and
dependents open. Route the material choice through existing operator-action handling (`42`) and
scoped `/cip` reconfirmation; resume only after the existing Git baseline passes. Independent admitted
work may still pass its own current proof; neither its success nor a recap clears the blocked action.

For a retained route without a matching structured record, the existing capture/handoff can contain:

```text
Step 1.1 / REQ-1; observed basis: direct app check returned Ready=false, Value=0.
Attempted approach: existing local adapter. Failed check: local proof requires Ready=true, Value=1.
Affected: 1.1 (gate), 1.2 [after: 1.1] (recovery). Accepted refs: none. Recoverable-only ref: <actual worker commit>; adapter source remains usable, not accepted.
Open action: /cip original planning conversation must resolve the changed result promise. Decision: wait, not weaken local proof. Consequence: 1.1 and 1.2 stay open; independent 1.3 may prove itself.
```

## Validation budget

For each acceptance criterion, name the narrowest available check and its exact selector in the
existing requirements/Verify prose when planning and before validation when executing, using `test:`,
`file:` or `review:` evidence. Reuse one result across criteria only when it proves each at compatible
current source and scope; do not duplicate setup or rerun unchanged compatible proof. Rerun affected
proof after source/scope drift. Measure selected validation from before setup through completion.
Target five minutes total elapsed, including setup and waits; report actual elapsed, selectors,
evidence reuse and limitations in the execution handback. Before exceeding ten elapsed minutes, name
the criterion, shorter alternatives and why none can obtain required proof; otherwise report evidence
incomplete and leave the affected step open. This is authoring/reporting guidance, not timeout
extensions or agent cancellation signals; preserve deterministic command timeouts, current typed
evidence, required review and human/publication gates. Do not widen to broad/premium routes to meet
the budget.
