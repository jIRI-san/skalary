# Proposed interaction

## Outcome and proposed behavior

Keep the decision in the same conversation. Explain each substantive option against the goal on first presentation. When the operator asks for details, go beyond repeating that brief: explain the practical and technical tradeoff, which promises stay intact or change, and the bounds of the action each answer would authorize.

## Components and boundaries

The existing question author owns the explanation and comparison; the operator need not translate a technical recommendation into a change of intent. Hosts collect the short question and matching labels; the conversation carries the reasoning. Existing planning, review and execution gates own substantive choices. This changes their operator-facing prompt, not their API, state or permission model.

## Caller-visible interface changes

**Caller → owner:** Operator selects `I need more details` in the current brief → asking agent returns an explanation and repeats the ordered choices, including the details option. The substantive default, labels, order and scope do not change. See [REQ-1 through REQ-3](requirements.md).

**Worked example:** A draft promises failed uploads will return immediately for manual retry. `Keep one attempt` preserves that promise; `Retry twice` would change it. Present those facts *before* asking. On `I need more details`, explain that two automatic retries may recover a transient failure but delay the failure notice; keeping one attempt preserves prompt reporting but leaves retry effort with the operator. Selecting a change at a planning question proposes a revision for confirmation; neither answer approves deployment. Re-offer `Keep one attempt`, `Retry twice`, `I need more details` in that order. A second request yields clarification, not a selection.

**Failure path:** A recommendation, timeout, dismissal, or ambiguous reply (including details mixed with a substantive selection) supplies no new approval. Keep the affected decision pending or respect cancellation; do not write a marker, change a checklist, start dependent work, or assert an unrecorded commitment. If there is no approved plan, explain using the stated goal and make the uncertainty explicit.

## Program flow

Delegated reversible choice → proceed within bounds, no prompt. Existing consequential operator gate → render brief → details loops back to that gate; an unambiguous substantive selection returns to its existing handler. A headless gate still reports operator action; explanation on interactive resume does not clear it.

```mermaid
flowchart TD
    choice{Who owns the choice?} -->|Delegated and reversible| proceed[Proceed within bounds without a prompt]
    choice -->|Consequential operator choice| gate{Interactive?}
    gate -->|No| wait[Report operator action and leave the gate pending]
    wait -->|Interactive resume| brief[Show the brief for the pending choice]
    gate -->|Yes| brief
    brief -->|I need more details| explain[Explain without deciding]
    explain -->|Re-offer the same choices| brief
    brief -->|Unambiguous substantive selection| handler[Return to the existing handler]
```

## Tradeoffs and open choices

Instruction text and a worked example fit a prompt-driven feature; static checks guard what ships, not every possible model response. Use a local exchange as behavioral evidence and say which host interactions were observed versus checked as contracts. Exact phrasing of explanations is delegated; gate semantics are not.
