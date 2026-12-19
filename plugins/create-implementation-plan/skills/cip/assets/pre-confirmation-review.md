# Optional pre-confirmation review

Use only after drafting when the operator requests a review or direct inspection cannot resolve a
named consequential design risk. Review that risk, not the entire plan by default. This is read-only
advice, not a new approval gate, report, receipt or review lifecycle. Do not review after
`planning-confirmed`.

Use one focused `secondary-model-high` call with the Independent role's `ReasoningEffort` within the
existing three-call ceiling; a fourth requires a new operator decision. Do not add a Judge,
applicability evaluator, panel or post-edit rerun. Describe the requested scope and report what was
actually examined, findings and limitations.
Do not present incomplete or unavailable review as clean or as evidence that work was examined.
The planner assesses findings directly using Simplicity First; no second model call is required.

The planner records this DR invocation and every finding disposition using the offered
`record_review_history` tool or installed `<cip-root>/scripts/ReviewHistory.ps1 -RepoRoot <absolute-root>
-PlanId <id> -EntryJson <json>`. Before dispatch record `Action: start`, `Kind: dr`, `Title`, exact
`Scope`, and `Source` describing the commit and current draft. Pass the returned history `Id` to
the reviewer. Save `Action: result`, `Id`, `Verdict`, full returned Markdown as `Report`, and all
`Findings: [{Id, Text}]`, including rejected advice and incomplete/unavailable results. For every
finding append `Action: decision`, `Id`, `FindingId`, `Actor`, `Outcome` and an evidence-backed
`Reason`, with a `Reference` when available. Outcomes are `accepted`, `rejected`, `deferred`,
`fixed` or `needs-operator`. Retain routine planner decisions as well as operator answers and changed
dispositions; an unresolved question stays `needs-operator`, never presumed approval.
This history is local and outside Git, not a plan report or live review authority. Report logging
failure without adding a planning gate or rerunning the review. Do not recover missing reasons by guessing.

Compare the sanitized request summary and confirmed interpretations with the affected draft. Identify
unsupported additions, omissions, scope shifts and material ambiguity. Keep intent-alignment questions
distinct from technical findings; bounded discretion, deferred work and intentional openness are not
drift. If a changed boundary or epic dependency is in scope, inspect only its relevant caller, owner,
contract and targeted sibling context, not every sibling artifact.

Surface relevant findings, uncertainty and outstanding operator decisions in the normal final
confirmation. Apply routine in-scope corrections directly; obtain an operator choice for a material
change to the requested outcome. An unavailable or incomplete optional review is not itself a gate,
but it cannot settle an unresolved material decision or authorize execution. No review adds permission
to publish, deploy, merge or perform other separately controlled effects.
