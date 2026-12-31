# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Add a keyboard-reachable **Ask Copilot** action for text selected in the open reader. A short
  composer displays the exact selected excerpt and the source. **Send** queues one question;
  **Cancel** sends nothing. Chat owns the answer.

## Components and boundaries

- Planning and execution keeps its rendered reader and auto-refresh. Wiki Overview keeps its
  existing text preview and selected-vault binding. Use the same interaction and outbound message
  shape, with local adapters for how the two readers identify a document. Do not introduce a shared
  runtime service or a plugin dependency to share a small interaction.
- Extend the existing scoped loopback handlers. Bind the send to the provider's current document,
  with a bounded JSON body and explicit click. Reuse source checks; neither read an arbitrary file
  nor reconstruct the whole document for the send. Keep drafts and excerpts out of new durable stores
  and logs. The normal session transcript is unaffected by this storage boundary.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

- **Reader to provider (REQ-1, REQ-2, DEC-2):** submit a provider-bound document identifier, the
  displayed quote, and the question. The provider checks the panel route, source binding, input
  shape and configured bounds. A selection moved to another document, rebind, empty or oversized
  input, or a refused request results in a visible explanation and no send. The quote represents
  what the reader displayed, not a Markdown line-range or a new file attachment.
- **Provider to current session (DEC-1, DEC-2):** use the documented `ctx.session.send` route, with
  `mode: "enqueue"` or its existing equivalent on the supported App. Frame the question separately
  from source label and quote; label the latter as reference data. Do not add a whole-file
  attachment, choose a recipient, or fetch linked context. Show a send receipt only after the SDK
  accepts the send. Preserve a rejected/uncertain draft and do not automatically retry an uncertain
  send. Queue admission does not prove a response.

## Program flow

```mermaid
flowchart TD
    A[Select text in open document] --> B[Ask Copilot: preview quote and write question]
    B -->|Cancel| C[No send]
    B -->|Send| D[Panel provider validates source and input]
    D -->|Rejected| E[Show reason without changing target]
    D -->|Accepted for submission| F[Queue in owning session]
    F -->|Refused or uncertain| G[Keep draft and show status]
    F -->|Receipt| H[Answer appears in chat when processed]
```

## Tradeoffs and open choices

- One-off questions use the App's conversation and require no thread storage. Persistent comments
  could keep context anchored to documents over edits, but add thread ownership, anchoring and
  resolution state that this use case does not need.
- A native editor handoff could reuse an editor experience, but would leave the current reader
  and depends on a verified integration for both repository and wiki sources. It is not the selected
  route.
- The SDK documents session sends; it does not prove queueing, visible chat receipt, or reply for
  these installed App canvases. Use the first Plan docs slice to exercise that contract; record native
  observations separately from fixtures.

## Planning estimates

**Estimated AI usage:** roughly 300-1,000 credits, low confidence and not a cap. Assumes the
repository's default-context GPT-6.2 Sol implementation route and GPT-6.3 Astra coordination and
review route. The low scenario assumes two focused patch passes, shared context reuse, and one
focused review; high adds App integration investigation, fresh context for failures, and two fix
and recheck passes. Includes implementation, orchestration, focused verification and review/rework;
excludes this planning turn and the operator's manual time.

| Model | Low: input / cached / cache write / output (M tokens) | High (same order) | Rate per M tokens, USD (same order) |
|---|---|---|---|
| GPT-6.2 Sol | 0.20 / 0.60 / 0.12 / 0.03 | 0.50 / 1.80 / 0.42 / 0.085 | 2 / 0.10 / 2.50 / 10 |
| GPT-6.3 Astra | 0.08 / 0.22 / 0.06 / 0.012 | 0.30 / 0.80 / 0.19 / 0.042 | 8 / 0.40 / 10 / 40 |

Sum the four priced categories for each model and divide the combined dollar cost by $0.01 per
credit, using [GitHub's pricing table](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing)
as of 2026-12-31. These are uncalibrated token scenarios at the default context rates; actual
cache reuse and retries are unknown.

**Complexity:** 5/10. Each reader needs a small integration, but they render text differently and
the owning App's queue behavior needs live qualification.

## Optional call stacks

The flow above covers the send and failure paths.
