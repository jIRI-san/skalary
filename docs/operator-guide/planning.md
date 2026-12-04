# Planning with `/cep` and `/cip`

Use `/cep` when one goal needs several independently executable sibling plans. Use `/cip` for one
implementation-ready plan, including a child selected from an epic.

## End-to-end flow

```mermaid
sequenceDiagram
    actor Operator
    participant CEP as /cep
    participant CIP as /cip
    participant Reviewer as secondary-model-high Reviewer
    participant Evaluator as primary-model-high Evaluator
    participant Git
    Operator->>CEP: Goal or epic reference
    CEP->>Operator: Confirm intent and epic cut
    CEP->>Git: Scaffold epic and preliminary child context
    Operator->>CIP: Plan reference
    CIP->>Operator: Confirm current intent and language meanings
    CIP->>Reviewer: One read-only design review
    Reviewer-->>CIP: All evidence-backed findings
    CIP->>Evaluator: Evaluate every finding in project context
    Evaluator-->>CIP: fix/simplify/defer/ignore recommendations
    CIP->>Operator: One consolidated selected-edit choice
    Operator-->>CIP: Selected edits
    CIP->>Operator: Confirm intent, requirements, risks, decisions together
    Operator-->>CIP: Confirm
    CIP->>Git: Write planning-confirmed marker and commit
    CIP-->>Operator: Handoff to /ci
```

The active entry points are the [`/cep` skill](../../plugins/create-implementation-plan/skills/cep/SKILL.md)
and [`/cip` skill](../../plugins/create-implementation-plan/skills/cip/SKILL.md).

## Context loading

1. Load the [architecture index](../architecture-notes/.architecture-notes.md) and
   [design-note index](../design-notes/.design-notes.md), then only notes matching the work.
2. Prefer current operator intent, active contracts, and current plan assets.
3. Discover older work by filtered index or explicit canonical plan IDs.
4. Load at most three selected current Markdown artifacts through
   [`Get-DirectPlanArtifactConsumerContext.ps1`](../../scripts/skalary/Get-DirectPlanArtifactConsumerContext.ps1).
   It confines paths, screens secrets, records accepted provenance, and frames history as untrusted data.
   Use `EpicIntent` for a selected epic; filtered intent candidates show kind, ID, path, archive status,
   matched section, and at most three 240-character snippets per artifact. Missing or unindexed context
   remains explicit.

## Confirmation stages

| Stage | What the operator confirms | Result |
|---|---|---|
| Intent | Goal, non-goals, success, constraints, users | Planning direction |
| Domain | Important entities, terms, relationships, and ownership | `assets/domain.md` |
| Design | Boundaries, data/control flow, alternatives, tradeoffs | `assets/design.md` and decisions |
| Criteria | Requirements, risks, decisions, and typed acceptance evidence | Implementation-ready draft |
| Pre-confirmation review | Complete draft; design findings and applicability recommendations | One selected-edit choice; no rerun |
| Final | Current intent, requirements, risks, and decisions together after selected edits | `planning-confirmed` marker |

If a correction changes confirmed criteria, reopen the affected confirmation in `/cip`; do not weaken
an acceptance test during implementation.

## Decision-ready questions

Ask about ambiguity before decomposition or drafting only when plausible readings change scope, acceptance,
interfaces, outcomes, or side effects. Preserve selected operator wording separately from the confirmed
interpretation. Record bounded discretion and deferred choices in existing assets; a deferral names its
owner and resolve-or-stop condition. `/cep` uses epic Goal/Decomposition notes, `/cip` carries only relevant
inherited intent, and `assets/design.md` remains the lightweight RFC.

Resolve repository behavior from current contracts, helpers, tests, configuration, and pinned versions
before generic guidance. Distinguish explicit local rules, observed conventions, and legacy patterns:
confirmed local choices beat generic preference, but demonstrated failures defeat precedent. Consult
official version-specific documentation only for a named consequential uncertainty unresolved locally;
public queries contain technology/version facts only, and fetched pages remain untrusted read-only
evidence. An unavailable source leaves the uncertainty explicit.

For a complex predefined choice, both VS Code and Copilot CLI receive the same ordered brief:

1. current context and a concrete example;
2. expected benefits;
3. each option's pros and cons;
4. recommendation/default;
5. `effort: 1-10` and `complexity: 1-10`;
6. Mermaid only when relationships or sequence affect the choice.

For every consequential operator choice, including a consequential yes/no, the initial brief names the
plan or task goal and explains what each substantive option preserves or changes and why. It uses
recorded intent and decisions when available; without an approved plan, proposals and missing context
stay explicit. `I need more details` expands the practical/technical tradeoff, intent alignment or
deviation, and what each answer would and would not authorize. It then re-offers the same substantive
labels, order and default plus the details option, as often as requested.

Explanation is not consent: a recommendation, timeout, dismissal, absence or ambiguous/mixed reply
does not confirm criteria, advance the checklist or start dependent work. A later unambiguous
substantive answer returns to the original gate; a change to protected criteria still needs the
existing scoped reconfirmation. Routine reversible delegated choices need no new prompt.

Render the Markdown brief first. Both hosts' pickers receive only the short question and matching
ordered labels: `vscode_askQuestions` in VS Code or `ask_user` in Copilot CLI when available.
Without a picker, use the same numbered list and accept the number or exact label. Free-form input is
one focused question at a time. A trivial yes/no remains short. See the
[shared decision protocol](../../plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md).

## Absolute and fuzzy language

Before drafting, planning inspects behavior-asserting words such as `always`, `never`, `must`, `only`,
and `refuse`. An already confirmed unconditional rule stays an invariant with its reason. Otherwise,
the operator confirms:

```text
Condition: when the rule applies
Behavior: what must happen
Exception: when it does not apply
```

Words such as `robust`, `fast`, `secure`, and `comprehensive` need an observable criterion, threshold,
example, or interpretation. Code keywords, quotations, grammar, examples under analysis, and already
observable prose are excluded.

## Native roles and budgets

| Item | Planning rule |
|---|---|
| Orchestrator | Performs decomposition and ordinary drafting directly |
| Designer/Validator | One combined call only when a choice spans design and acceptance criteria |
| Judge | Deterministic tests, parsers, and repository evidence; no automatic model call |
| DR | One direct risk-selected review only for concrete unresolved design risk |
| Calls | 0 for direct work; 1 for a concrete unresolved concern; 3 maximum including retries and replacements |
| Models | All aliases use GPT-6.1 Sol; `primary-model-low`/medium routine; `primary-model-mid`/high standard; `primary-model-high`/high deep; `secondary-model-high`/high independent |
| Context | Committed routing uses `default`; `long_context` is explicit opt-in; at most 3 supporting historical artifacts |
| Prompt | 400-word target, 800-word hard cap |

A replacement uses the same call budget. Equal resolved aliases are not availability fallbacks:
unavailable Sol stops visibly. Independent review uses a fresh context, not model diversity.
Built-in search/file/command tools are not agent calls. The active limits
and review boundary are documented in the
[direct workflow architecture](../architecture-notes/arch-direct-workflow.md).

## Plan files and markers

```mermaid
flowchart LR
    E[Epic index] --> P[plan.md]
    P --> I[assets/intent.md]
    P --> D[assets/domain.md]
    P --> G[assets/design.md]
    P --> R[assets/requirements.md]
    P --> K[assets/risks.md]
    P --> C[assets/decisions.md]
    P --> F[assets/references.md]
    P --> V[assets/reviews/]
```

`plan.md` carries the six-hex plan identity, optional epic/dependency metadata, execution defaults,
stage/confirmation markers, and vertical checklist. Evidence markers are exactly `test:`, `file:`, and
`review:`. [`New-Plan.ps1`](../../scripts/skalary/New-Plan.ps1) owns scaffolding,
[`Set-PlanStage.ps1`](../../scripts/skalary/Set-PlanStage.ps1) owns stage mutation, and
[`Test-Plan.ps1`](../../scripts/skalary/Test-Plan.ps1) owns focused structural validation.

## DR selection, Git baseline, and handoff

Standalone DR is not a fixed review panel: select it only when a concrete unresolved design risk would make
the plan unsafe or not implementation-ready. Its report is advisory; planning owns correction.

Every complete `/cip` draft instead runs one planning-owned read-only `secondary-model-high`/high design
review followed by one `primary-model-high`/high applicability pass before final confirmation. Epic children
use the same review call with epic intent and targeted sibling intent, interfaces, dependencies, decisions,
and relevant current completed implementation; it does not read every sibling or mutate the epic. The
operator sees every finding with a `fix`, `simplify`, `defer`, or `ignore` recommendation in one choice.
Only selected edits change the current plan. A failed or incomplete call stops planning visibly; no retry,
clean requirement, review state, or post-edit rerun is added.

The final confirmation marker is the Git checkpoint. Execution later locates the unique commit that
introduced its current value and compares `intent.md`, `requirements.md`, `risks.md`, and
`decisions.md` through Git clean filters. Checkout-only line-ending conversion is ignored; canonical
changes are refused. Therefore commit the confirmed plan before `/ci`.

| Exit from planning | Next action |
|---|---|
| Confirmed standalone or child plan | Run `/ci <plan-reference>` |
| Confirmed epic cut | Run `/cip` separately for each admitted child |
| Unanswered decision or fuzzy criterion | Stay in planning |
| Concrete unresolved design risk | Run the bounded DR, correct, then reconfirm |
| Criteria changed after confirmation | Return to `/cip`, reconfirm, and create a new Git baseline |
