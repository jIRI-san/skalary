# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- DEC-1 - Direction selected by the operator: extend the existing local resolver and reuse
  it across topic-writing commands. Do not duplicate per-skill resolution orchestration.
  The operator confirmed this plan and all decisions on 2026-12-31.
- DEC-2 - Confirmed scope: explicit full paths may create roots and descendants
  for save, capture, Inbox filing, topic creation and manual eligible meeting filing.
  Preserve existing ID/Inbox selectors and capture ProjectId/child-path compatibility.
  No read-only, repository-binding, UI picker or scheduled/inferred creation expansion.
- DEC-3 - Existing project limits: flat topic-ID folders with Parent metadata; four topic
  levels including the root; bound selected wiki; no implicit reparenting, refiling or
  provider authorization. Source: personal-wiki.design.md boundary table and current helper.
  Extend only explicit named-path behavior and the old existing-root restriction.
  Owner: repository operator. Simplicity-first.design.md requires a local fix, not a service,
  schema or transaction framework. No dependency, model or storage-format change.
- DEC-4 - Confirmed failure tolerance: validate inputs, path, selected-content identity and
  meeting admission before topic creation; duplicates do not create unused branches.
  On actual write/I/O interruption, requested empty topics may remain. Retain the existing
  writer's rollback where present, explicitly report failures/partial results, and never
  silently save elsewhere or claim complete success. No broad deletion rollback.
- DEC-5 - Packaging boundary: edit native publisher sources under plugins/personal-wiki,
  update the relevant design note and regenerate owner version/catalog with existing tooling.
  ARCH-Install-Confinement prohibits repository-local plugin mirrors without separate
  operator permission. No installation or live personal vault writes for proof.
- DEC-6 - Planning agreement: operator assigned REQ-1 through REQ-5 Must at final review. Must
  stays required; Should is orchestrator-owned and Could implementor-owned, but neither
  authorizes omission here because no omission branch is proposed. No priorities inferred.
  Confirmation is planning-only, not implementation, PR, merge, deployment or provider approval.
