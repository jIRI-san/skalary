# Intent

Operator confirmed the final agreement on 2026-12-18 and assigned REQ-1 Must.

## Goal

Keep valid accumulated review history inspectable without removing the current bounded local read.

## Desired outcome

Show a recent subset within 8 MiB and an explicit omission/local-storage notice rather than make the entire history unavailable.

### Operator request summary and confirmed interpretation

- Source/date: operator in this App planning conversation, 2026-12-18.
- Request summary: plan follow-ups 1 through 3 and archive item 4. The operator confirmed the scope boundaries after reviewing the tradeoffs.
- Final agreement: "Confirm all as Must" on 2026-12-18 confirms the displayed outcome, proof and limits; it does not authorize implementation.
- Confirmed interpretation: select the local bounded-subset direction, ordered by most recently updated files; preserve every file and explicit failure behavior.
- Scope/exception: omitted older reports remain accessible locally, not through a new canvas browser. Omitted contents are not validated during that refresh and imply no resolution. Selected unsafe/corrupt records still fail explicitly rather than being silently skipped.
- Needed outcome and acceptable simpler alternatives: a useful partial view with a notice is accepted instead of in-canvas access to every retained run.
- Optional quality improvements and consequential planner-added precision: no pagination or older-run viewer is proposed. Existing byte budgets are retained; deterministic tie-breaking is an implementor detail, not a new time/SLA promise.

## Success signals

- A valid over-budget store displays the recent subset and truthful omitted count; selected bytes fit the existing budget and disk hashes are unchanged.
- Updating an older review's disposition can bring it into the subset; selected invalid content produces an explicit history error without hiding plan/session sources.

## Non-goals

- Deleting or rewriting history, new databases/services/caches, background compaction, in-canvas older-run navigation, concurrency redesign, budget increases and live App qualification.

### Delegated discretion and deferred choices

- Authorized choice and bounds: implementor chooses minimal additive projection metadata and private deterministic selection details within DEC-1/DEC-2.
- Deferred choice, owner, and resolve-or-stop condition: no unresolved priority or behavior choice remains. If preserving the read guards requires a larger storage/navigation design, stop and return here.

## Definition of done

- REQ-1 passes the focused local reader/renderer fixture route, the existing history cases remain valid, publisher copies follow canonical tooling and the relevant design notes describe the partial view. This is not a storage migration or a delivered fix at planning time.
