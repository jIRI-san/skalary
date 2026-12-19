# Intent

## Goal

Let the operator understand a consequential choice in the context of the whole plan or task without accidentally making that choice.

## Desired outcome

An operator sees the goal impact up front and can ask for more explanation before giving a substantive answer. Work already delegated to the agent needs no extra approval.

### Operator request summary and confirmed interpretation

- Source: request relayed for Skalary issue #40 on December 3, 2026.
- Request summary: offer `I need more details` on consequential choices. Both the initial brief and any explanation should describe the technical tradeoff and how each choice preserves or changes the task goal and recorded intent.
- Operating intent: continue within delegated bounds and record reversible decisions for later review.
- Proposed interpretation: include consequential yes/no questions, but treat explanation as non-approval. If no plan is approved, state the task goal and distinguish proposals from recorded intent.

## Success signals

- Before answering, the operator can distinguish an option that preserves the goal from one that changes it. Asking twice leaves the decision pending twice.
- A routine in-scope choice does not interrupt the operator; a real human-only gate stays closed.

## Non-goals

- No new service, agent, monitor, intake system, adapter, approval mechanism, ADO or permission plumbing; no QZ, deployment, merge or issue closure. No routine extra prompt, blanket rewrite of free-form questions or mandatory premium eval.

### Delegated discretion and deferred choices

- After admission the agent may make routine reversible choices within confirmed criteria (wording, fixture placement, small implementation details). Note consequential assumptions with rationale and consequence in the ordinary handback for later revision; no new ledger.
- The operator owns human-only gates and material changes to intent. Pause the affected work; continue independent, already-admitted work within the existing dependency/authority boundaries. No new scheduler or automatic permission to proceed.

## Definition of done

- Proposed finish after signoff and explicit admission: one reviewed, unmerged PR on the clean issue branch targeting `main`; hand back focused evidence, consequential choices and blockers. The issue links to the reachable confirmed Git plan revision, not a copy. See [decisions](decisions.md).
