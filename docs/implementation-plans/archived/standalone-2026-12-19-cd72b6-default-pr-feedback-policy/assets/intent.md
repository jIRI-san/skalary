# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Apply the factory's PR-feedback rules to the ordinary interactive skill before doing the factory update.

## Desired outcome

Default `/process-pr-comments` admits eligible feedback and renders `GHC: ` replies while keeping
distinct operator decisions for feedback selection, edits and publication.

### Operator request summary and confirmed interpretation

- Source/date: operator discussion, December 19, 2026, building on plan `18c70c`.
- Request summary: deliver the feedback rules in the existing skill first through a separate plan,
  then proceed with the factory update.
- Confirmed direction: apply the rules by default, not behind a mode; offer explicit selection of
  an exact current review item when its origin is unverified. Known automation stays ineligible.
- Scope: ordinary interactive review; preserve existing approvals. No changes to `18c70c` in
  this plan. The later factory route keeps its distinct unattended provenance and authorization.
- Simpler path: reuse the current review snapshot and let the operator select an unverified item
  locally. No new GitHub acknowledgment, human-provenance service or factory dependency.
- Confirmed precision: bind local selection to the PR and item revision, recheck it before use,
  and render the prefix before the operator approves the exact reply.
- Final planning confirmation: the operator assigned Must to REQ-1 and REQ-2, with no omission branch.

## Success signals

- Known automation and unselected third-party or unverified feedback cannot enter a proposal.
- The same visible prefixed body is previewed and posted, subject to approved SHA substitution;
  existing freshness, deduplication, edit and release gates stay in force.

## Non-goals

- No new dependencies, credentials, service, persistent policy store, mode, factory runtime changes,
  live provider writes for validation, or installation/update of the plugin.

### Delegated discretion and deferred choices

- Leave helper signatures and internal snapshot representation to implementation.
- The factory plan owns its Qz-backed provenance and runtime effects after the standalone behavior
  is delivered. Reuse focused interactive proof against the later integrated source.

## Definition of done

- Focused offline proof demonstrates the default scope and approved reply path. Document the
  observable change in the existing skill design note.
