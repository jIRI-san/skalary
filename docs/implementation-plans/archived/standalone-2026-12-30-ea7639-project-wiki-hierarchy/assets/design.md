# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Open a project in the Wiki sidebar, expand its areas, and read the selected topic or note on the right. The breadcrumb shows context, such as `Atlas / API / Authentication`. The existing one-pane narrow layout retains a way back to the tree (REQ-1).
- Ordinary capture identifies the project before comparing areas. It files to the deepest clear match and creates a missing branch under the evidence rule, without waiting for approval on each note (REQ-2).

## Components and boundaries

- Extend the existing local topic record with an optional parent ID. Keep storage keyed by topic ID rather than nested folder names so the helper can keep using scoped ID lookup and ordinary Markdown links. Root topics have no parent. Use one catalog for search, capture and browsing (DEC-1).
- Reuse the capture skill for meaning-based classification and the packaged PowerShell helper for checking and applying one bounded capture. The agent uses existing capture context and saved reference summaries, not a separate model service (DEC-2, DEC-3).

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- `pw-topic` to vault helper: explicit root creation registers a project and returns a topic ID. Unresolved or ambiguous path lookup reports the problem; it does not reinterpret the operator's chosen project (REQ-1, DEC-1).
- `pw-capture` to vault helper: inspect one permitted source; resolve a known project and inspect a bounded set of saved summaries for that project when needed. Submit a destination topic ID or a branch proposal scoped to an existing ancestor, plus evidence selectors. The helper rechecks source deduplication, vault identity, ancestry, depth, sibling collisions, and the provenance of a prior capture selector. Return the actual saved note and destination or report a rejected write. Semantic relevance is the agent's decision, not a deterministic score the helper claims to prove (REQ-2, REQ-3).
- Overview renderer to browse projection: topic rows add a parent ID, and requests retain scope-bound topic and note selectors. The right reader opens only a note from the selected topic or Inbox; a stale selector reports an error. Source text remains inert (REQ-1, DEC-3).

## Program flow

```mermaid
flowchart TD
    A[New readable capture] --> B{Which known project?}
    B -->|Unclear or absent| C[Save to Inbox]
    B -->|Known project| D{New distinct area supported?}
    D -->|No| E[File under deepest clear existing topic]
    D -->|Yes| F[Validate and create missing branch within that project]
    F --> G[File under new topic]
    E --> H[Browse tree and read note]
    G --> H
```

## Tradeoffs and open choices

- Selected: Auto-file and grow clear project branches. This adds evidence lookup and bounded writes but removes per-branch approval. The approval-first alternative is simpler at write time but makes routine tree growth depend on the operator.
- Same-named areas and ambiguous projects are separated by project-first routing. A known ancestor is useful when the new area is unproven; Inbox is for unresolved project identity.
- Greenfield scope rules out migration, retroactive classification and parallel compatibility paths (DEC-3).

## Planning estimates

**Rough implementation effort:** 3-5 days, assuming reuse of the capture helper, native Wiki Overview sidebar and reader, and disposable vault fixtures. This is a planning estimate, not measured duration.

**Complexity:** 7/10. Project scoping and evidence-backed writes must agree at the capture skill, helper and renderer boundaries without trusting model text as authority.

## Optional call stacks

The flow above is sufficient; the packaged helper owns all writes.
