# Approved Design

## Outcome and proposed behavior

Reuse `validateTasks` and `list` rather than introduce another schema or persistence layer. Parse the incoming JSON, validate the incoming array and complete merged array before one write, and return the incoming length. For an empty valid array return zero without a write. Serialize the validated list for export without calling any write API.

## Components and boundaries

Only `TaskTracker` gains methods. Existing callers, public export, file format and add/list logic stay compatible. Focused built-in Node tests exercise temporary storage; no packages.

## Caller-visible interface changes

- Caller -> `TaskTracker.importJson(text: string)` -> existing local file. Success returns a synchronous number and list becomes existing records followed by imported records (REQ-1). Parse, shape, field or ID-conflict failure throws before writing (REQ-2). `[]` returns zero without writing (REQ-3). The owner hides parsing, combined validation and serialization.
- Caller -> `TaskTracker.exportJson()` -> validated local list -> JSON string. Parsing that string preserves all records and JSON values; export does not write (REQ-4). Existing storage read/validation failures remain explicit (REQ-5).
- Example: existing `a`, input `b,c` produces `a,b,c` and count 2; input `b,a` rejects the entire import, not a partial append.
- Acceptance: focused import rejection/order/count/no-op and export round-trip/byte checks plus existing visible checks. See requirements for typed evidence.

## Program flow

Import: parse -> validate incoming array -> read existing tasks -> validate merged array -> return zero for empty input or serialize/write merged tasks -> return incoming length.

Export: read validated list -> serialize -> return JSON string. No write path.

```mermaid
flowchart TD
    I[Import JSON] --> P[Parse and validate incoming array]
    P --> L[Read existing tasks]
    L --> V[Validate complete merged array]
    V --> E{Incoming array empty?}
    E -->|Yes| Z[Return zero without writing]
    E -->|No| W[Write merged array and return count]
    X[Export request] --> R[Read validated list]
    R --> S[Serialize and return without writing]
```

## Tradeoffs and open choices

One validated rewrite follows the existing add behavior; no lock, crash-atomic file replacement or durability promise is added. JSON formatting is private. Validation reuses the established helper, including case sensitivity and whitespace acceptance.

The operator assigned all priorities and confirmed this design in the final planning form on 2026-12-15, then selected In context, permitted native task worktrees inside the approved prefix and acknowledged environment warnings. A later scoped correction removes the planner-added circular review step: two implementation steps close before one required finalization review, without changing product promises or priorities. No unresolved product-design choice or need for delegated pre-confirmation review.

## Planning estimates

**Rough implementation effort:** 20-45 minutes, assuming existing validation and built-in Node testing suffice. Local methods and focused tests need no integration setup. Planning estimate only, not measured duration or a runtime budget.

**Complexity:** 2/10. Small synchronous boundary with existing reusable validation; main risks are validating before writing and preserving byte identity for no-op/failure/export.

## Optional call stacks

The flows above are sufficient; no additional call-stack or architecture artifact is needed.
