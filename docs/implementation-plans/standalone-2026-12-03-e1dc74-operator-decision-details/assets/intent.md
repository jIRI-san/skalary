# Intent

## Goal

Let the operator understand a consequential choice in the context of the whole plan or task without accidentally making that choice.

## Desired outcome

An operator sees the goal impact up front and can ask for more explanation before giving a substantive answer. Work already delegated to the agent needs no extra approval.

### Selected operator wording and confirmed interpretation

- Source: operator wording relayed for [issue 40](https://github.com/jIRI-san/skalary/issues/40), 2026-12-03.
- Feature: “each such question needs to have option "I need more details" to which will agent respond with more details not only on the technical side, but also how it changes or aligns with the plan and the captured intent, and whether it is deviating from it in any way”.
- Initial brief: “the details given with questions should be not only technical, but also look at the wider goal of the plan or task and consider that and inform operator about how well it aligns”.
- Operating intent: “work to completion and to take best effort independet decisions which i can revise when i am back”.
- Interpretation for signoff (not yet confirmed): “each such question” means a consequential decision the operator actually needs to make, including a consequential yes/no. An explanation is not consent. If there is no approved plan, use the stated task goal and identify what is still proposed; do not invent recorded intent.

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
