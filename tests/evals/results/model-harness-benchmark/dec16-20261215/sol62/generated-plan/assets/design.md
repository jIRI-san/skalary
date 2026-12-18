# Approved Design

## Outcome and proposed behavior

Reuse the current task validator and local storage. Do not write until the whole batch and merged records pass validation.

## Components and boundaries

Only the local `TaskTracker` interface changes. The class hides parsing, validation, duplicate detection, and serialization.

## Caller-visible interface changes

- Caller -> `TaskTracker.importJson(text)` -> imported count; for example, importing two fresh IDs after one stored record returns `2` and lists three tasks (REQ-1). A malformed, invalid, or duplicate batch throws before any write, while `[]` returns `0` with no write (REQ-3).
- Caller -> `TaskTracker.exportJson()` -> JSON string; parsing gives the same records and values in stored order, with no file change (REQ-2). Invalid storage or read errors retain explicit failure.
- `list()`, `add(task)`, and the public export stay compatible (REQ-4).

## Program flow

```mermaid
flowchart TD
    I[Import JSON] --> V[Parse and validate incoming tasks]
    V --> E{Empty batch?}
    E -->|Yes| Z[Return zero without writing]
    E -->|No| M[Read and validate the merged list]
    M --> W[Serialize, write once, and return count]
    V -->|Invalid| X[Throw before writing]
    M -->|Invalid| X
    O[Export JSON] --> L[Read and validate stored tasks]
    L --> J[Return JSON without writing]
```

## Tradeoffs and open choices

Reuse the existing validator instead of a parallel schema. No overwrite or skip behavior is acceptable. No product behavior change is proposed beyond REQ-1 through REQ-4.

## Planning estimates

**Rough implementation effort:** 15-30 minutes, assuming the current validator and built-in Node test runner are reusable. Excludes real approval and admission waits.

**Complexity:** 2/10. The change is local; the main risk is preserving data across validation and serialization.
