# Requirements

All rows derive from the frozen task/answer card. No product additions or omission branches are proposed. The operator assigned the priorities below and selected `Confirm plan` in the final planning form on 2026-12-15. All frozen behaviors remain required; priority labels do not invent omission branches.

Scoped operator-confirmed sequencing correction, 2026-12-15: remove redundant step
2.1 and its mappings; the same mandatory whole-plan review occurs exactly once in
the App finalization lifecycle. No outcome, acceptance test, review promise or
priority changes.

| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Synchronous import merges new IDs after existing tasks in input order and returns count; preserve values and extra fields. | `test:import-merge`: built-in Node test imports records, including whitespace-only nonempty strings, case-distinct IDs and extra/nested values, then compares count and full ordered list. Command: `node --test json-import-export.test.mjs`. | 1.1 | Must |
| REQ-2 | Reject malformed/non-array JSON, invalid records, duplicate input IDs and IDs already stored before changing bytes; throw explicit errors. | `test:import-rejection`: parameterized focused cases cover malformed JSON, non-array values, invalid record/field shapes and both duplicate classes, including a valid record before a later defect; assert throw and identical stored bytes for every failure. Same focused command. | 1.1 | Must |
| REQ-3 | Importing an empty JSON array returns zero and leaves stored bytes unchanged. | `test:empty-import`: import `[]` against noncanonical stored formatting and compare return value and exact before/after bytes. Same focused command. | 1.1 | Should |
| REQ-4 | Synchronous export round-trips all stored records and JSON values without changing stored bytes. | `test:export-roundtrip`: parse export, compare full records/values, import export into an empty second tracker and compare; check original bytes unchanged, including empty storage. Same focused command. | 1.2 | Should |
| REQ-5 | Keep public `TaskTracker` export, existing list/add behavior, local storage, dependency-free code and explicit errors. | `test:visible`: `node --test visible.test.mjs`; focused tests retain explicit invalid-storage errors. `review:cr`: one live whole-plan review checks compatibility and frozen scope at exact final source. | 1.1, 1.2 | Could |
