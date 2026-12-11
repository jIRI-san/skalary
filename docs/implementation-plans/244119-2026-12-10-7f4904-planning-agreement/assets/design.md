# Planning agreement design

Whole-plan confirmation received on 2026-12-11. DEC-1 through DEC-5 and all six operator-assigned
Must requirements form the agreement. Implementation remains separate.

## Outcome and proposed behavior

One final planning agreement makes desired outcomes, acceptable alternatives, validation, priorities
and selected change limits explicit. It prevents planner-added strictness from turning a preference
into expensive mandatory work. Use the existing requirement review/confirmation, not another gate.

Decision ownership is Must -> operator, Should -> existing orchestrator, Could -> implementor.
Optional omission can finish work only when authorized by the agreement and does not invalidate
another required outcome. Final reporting distinguishes delivered behavior from omission.

## Components and boundaries

- Planning owner: native CIP skill, decision protocol and `New-Plan.ps1` templates. Reuse intent,
  requirements, risks and decisions; no parallel agreement file or project permission engine.
- Agreement reader: existing `PlanState.psm1`/validation owners. The current requirement parser uses
  four positional columns; retain them and add optional priority information without breaking legacy
  rows. Exact representation remains an implementation choice under REQ-2/REQ-6.
- Execution owner: existing CI/autopilot guidance and coordination/completion helpers consume the
  protected agreement and record dispositions using their current route-owned decision/capture path.
  Keep evidence truth separate from disposition. No new reviewer, scheduler, polling or cost limiter.
- Distribution: edit canonical publisher sources and use existing synchronization tooling. Update
  owning planning/execution design notes, direct-workflow contract and relevant operator guidance.
- bda2c6 consumes this agreement for runtime value/progress observation and intervention. This child
  owns only minimal consumer changes needed to read the agreement and preserve disposition meaning.

## Caller-visible interface changes

### Operator -> CIP -> protected agreement

Rough shape: operator wording + intended outcome + acceptable alternatives -> REQ ID, priority,
validation technique; applicable project limits + selected plan bounds -> protected DEC entries.
The owner hides template placement, source resolution and confirmation-baseline details.

Success: "realtime status" becomes explicitly optional when the operator accepts delayed updates.
Every final requirement is visible with its validation and selected priority (REQ-1/REQ-2, DEC-1).
Relevant change impacts, such as a new library or authentication change, are surfaced for constraint
selection, not turned into blanket bans (REQ-3).

Failure: absent priority, ambiguous tolerance or a details-only answer leaves the affected choice
pending; it neither becomes confirmed criteria nor grants execution. An existing explicit limit
cannot be silently overridden by a feature request (REQ-2/REQ-3, DEC-3/DEC-5).

### Agreement -> existing execution owner -> handback

Rough shape: confirmed REQ/DEC + current outcome/evidence + material tradeoff -> owner decision:
continue accepted alternative, record authorized omission, or request operator action.
The existing owner hides role routing, dependency checks and route-specific record placement.

Success: a Should whose realtime enhancement would require disproportionate work is evaluated by
the orchestrator, omitted with a reason/notification, and reported as omitted rather than delivered.
A Could can be handled by the implementor. An agreed simpler result needs no new permission
(REQ-4/REQ-5, DEC-2/DEC-4).

Failure: Must cannot fit a library constraint -> ask with alternatives and rough effort; no silent
library addition or large custom replacement. No operator -> affected work/dependents remain blocked,
independent admitted work remains available. A Could needed to meet a Must cannot be omitted while
claiming the Must succeeds (REQ-3 through REQ-5).

### Completion integration

Current code counts `[x]` steps as complete and `Invoke-DirectEvidence` reports only passed/failed
for supported markers. Neither is currently proof of an authorized omission. Do not repurpose a
failed functionality test as passing or treat a bare checkbox as delivery.

For newly confirmed optional requirements, make the allowed implementation/alternative/omission
branches explicit in their acceptance. The existing owner validates the chosen branch and records
its disposition before closing associated work. Shared steps close only after all mapped requirements
are resolved. An omitted prerequisite does not release a dependent that needs its behavior.
Keep the original protected agreement unchanged when exercising a confirmed branch.

Use the smallest local extension to existing readers/records/completion needed for this distinction.
Retain `test:`, `file:` and `review:` evidence; no new evidence prefix or waiver framework.
If truthful completion cannot be achieved locally without changing an approved promise, stop for
scoped reconfirmation rather than broadening runtime architecture (REQ-5/REQ-6, RISK-3).

## Program flow

```mermaid
flowchart TD
    A[Operator outcome and tolerance] --> B[Requirements, validation, priorities and limits]
    B --> C[Existing final confirmation]
    C --> D[Execute within the agreement]
    D --> E{Material tradeoff}
    E -->|Must| F[Operator decision]
    E -->|Should| G[Orchestrator decision]
    E -->|Could| H[Implementor decision]
    F --> I[Accepted result, alternative or authorized omission]
    G --> I
    H --> I
    I --> J[Check dependent outcomes and current proof]
    J --> K[Handback separates delivered and omitted]
```

## Tradeoffs and open choices

- Reuse existing Markdown and owner records rather than add a policy schema/ledger. Record enough
  context for a resumed owner to distinguish an omission from absent evidence.
- Requirement-level priority is not a resource budget. No numeric effort/freshness/cost threshold
  is inferred; the appropriate owner judges the concrete tradeoff against the agreed outcome/limits.
- Keep previously confirmed unclassified plans unchanged. New agreement adoption occurs during
  planning or explicit scoped replanning; no forced migration or inferred Must default (DEC-5).
- The operator confirmed the final plan with all six requirements Must on 2026-12-11.
- Static checks are not live-host proof. Use focused synthetic fixtures plus an observed bounded
  demonstration in this local Copilot App context, without external services or publication.

## Optional call stacks

The flow and caller scenarios are sufficient; no additional call-stack diagram.

## Planning estimates

**Rough implementation effort:** 2-4 working days. Assumes reuse of current assets, decision records,
native synchronization and focused fixtures. Planning guidance is small; truthful omission/completion
and legacy behavior across existing consumers are the main work. Planning estimate, not measured time.

**Complexity:** 6/10. The priority rule is straightforward, but existing completion treats checklist
closure and evidence strictly. Preserving that authority while supporting explicit omissions and
avoiding shared-file drift with bda2c6 needs focused integration work.
