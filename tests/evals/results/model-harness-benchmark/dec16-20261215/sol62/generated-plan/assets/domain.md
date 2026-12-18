# Domain Model

## Terms and meanings

- A task is a record with nonempty string `id` and `title`, boolean `completed`, and optional extra fields.
- Nonempty means length greater than zero; preserve whitespace. IDs compare case-sensitively.

## Actors and boundaries

- The local caller supplies JSON to `TaskTracker` and receives a result or an exception.
- The public class owns synchronous access to its existing local JSON-array file.

## Interfaces and ownership

- `list()` and `add(task)` retain existing behavior. `importJson(text)` returns a number and `exportJson()` returns JSON text.

## Invariants

- IDs are unique. Stored tasks precede imported tasks. Neither rejection nor a read-only operation rewrites the file.
