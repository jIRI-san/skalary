# Intent

## Goal

Add dependency-free JSON import and export to the existing synchronous local `TaskTracker`.

## Desired outcome

### Selected operator wording and confirmed interpretation

- Source/date: Frozen DEC-16 task and fixture answer card, 2026-12-15.
- Operator wording: "Import merges new IDs after existing records, preserving input order. Return the imported count."
- Interpretation: Keep old records, append all supplied new records or reject the batch, and preserve values, fields, and order. The fixture confirms this behavior, not plan approval.
- Scope/exception: `[]` returns zero without writing. Export is read-only. Rejections throw before stored bytes change.
- Needed outcome and acceptable simpler alternatives: Methods on the same public class and local JSON file. Export formatting is free; value preservation is not.
- Optional quality improvements and consequential planner-added precision: None proposed. A separate local regression file is a proof technique, not a product requirement.

## Success signals

- A caller can add, list, import and export a nonempty local task list with the same `TaskTracker` export.
- Invalid input and duplicates throw; file bytes remain unchanged on rejection, empty import, and export.

## Non-goals

- No replacement/overwrite import, UI, cloud, network, dependencies, authentication, deployment, or public/provider action.

### Delegated discretion and deferred choices

- Private helper shape and output indentation may vary without changing behavior.
- Uncovered material questions and real human approvals stop the affected work. No discretion to weaken criteria.

## Definition of done

Meet REQ-1 through REQ-4, run the exact visible check, preserve artifacts, and report to the creating session. The operator separately confirmed the plan and all four Must priorities on 2026-12-15; CI admission and real human gates still apply.
