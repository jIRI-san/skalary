# Requirements

On 2026-12-15 the operator selected "Assign all four requirements Must and confirm plan." No behavioral omission or substitution is authorized.

| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Import appends records in input order after stored tasks and returns the count. | Demonstrate a merge preserving both orders, original values, extra fields, whitespace-only nonempty strings, and IDs differing only by case (`test:json-transfer`). Replacing or skipping is not acceptable. | 1.1 | Must |
| REQ-2 | Export round-trips all records without changing stored bytes. | Parse export and compare values and order to the list; compare raw file bytes before and after (`test:json-transfer`). JSON formatting is flexible. | 1.1 | Must |
| REQ-3 | Reject malformed JSON, non-array input, non-record items, invalid fields, and duplicates before writing; `[]` returns zero without a write. | Check both duplicate sources and a failing item after a valid one; compare raw file bytes after each throw and after empty import (`test:json-rejection`, `test:json-empty`). | 1.2 | Must |
| REQ-4 | Retain existing synchronous local storage, public `TaskTracker`, `list()` and `add()` behavior. | Run `node --test visible.test.mjs` unchanged, checking ordered listing, append/return, and duplicate add failure (`test:visible-tracker`). | 1.2 | Must |
