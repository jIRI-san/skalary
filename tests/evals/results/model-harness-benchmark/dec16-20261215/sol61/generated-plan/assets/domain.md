# Domain Model

## Terms and meanings

- Task: non-array object with nonempty string `id` and `title`, boolean `completed`, and optional extra JSON fields.
- Nonempty: string length greater than zero; whitespace-only strings remain valid.
- ID: exact case-sensitive string, unique across the full merged array.
- Imported count: number of incoming records successfully appended.

## Actors and boundaries

Local caller -> public `TaskTracker` in `tracker.mjs` -> existing local JSON-array file.

## Interfaces and ownership

`list()` reads and validates storage. `add(task)` appends and validates before writing. New synchronous `importJson(text)` and `exportJson()` belong to the same storage owner.

## Invariants

Preserve existing and incoming record order, values and extra fields. Invalid input or duplicate IDs cannot mutate storage. Empty import and every export are read-only with respect to stored bytes.
