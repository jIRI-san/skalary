# Intent

## Goal

Make explicitly requested wiki destination hierarchies work consistently across topic-writing commands.

## Desired outcome

For a selected file and destination `topicA -> section B -> subsection X`, reuse matching
levels, create missing levels including the root, and save the unchanged selected payload
under subsection X. The hierarchy is logical topic ancestry, not nested filesystem folders.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning request, 2026-12-31.
- Request summary: remove the difference between capture and save so wiki commands can
  create a named destination hierarchy when explicitly requested.
- Confirmed direction: the operator selected shared hierarchy resolution rather than
  agent-orchestrated calls to create individual topics.
- Confirmed interpretation: cover pw-save, pw-capture, pw-file, pw-topic,
  and explicitly requested eligible pw-meetings filing. Read-only commands, bindings,
  Overview pickers and scheduled/inferred routing gain no creation behavior.
- Needed outcome: create/reuse the named path and perform the selected operation at its
  leaf. Existing topic-ID and Inbox routes remain valid. No reduced functional alternative
  is approved; the operator assigned all five requirements Must.
- Planner precision accepted at final confirmation: preserve the four-level limit, reject
  ambiguous siblings, validate content before creating topics, return existing content
  on duplicates without creating unused branches, and report partial I/O failures.

## Success signals

- Saving a selected original plus attachment to a wholly missing three-level path produces
  one logical chain and a byte-identical bundle linked at the leaf.
- The other topic-writing commands use the same sibling matching and missing-level rules.
- Repeating an operation reuses its existing result rather than duplicating or moving it.

## Non-goals

- No automatic topic invention beyond the existing evidenced capture route.
- No depth-limit increase, storage migration, reparenting, or movement of already-filed content.
- No new UI controls, provider integration, dependencies, repository bindings, or schedules.
- Planning does not perform wiki writes, implement the feature, publish a PR, or install plugins.

### Delegated discretion and deferred choices

- Selected direction: reuse and locally extend the existing resolver and topic writer.
  Private function names and helper decomposition remain implementation choices.
- Final planning confirmation on 2026-12-31 accepted REQ-1 through REQ-5 as Must, the
  caller promises, risks, decisions and stated I/O-failure tolerance. No pending planning
  choice; implementation still requires normal execution admission.

## Definition of done

- Confirmed requirements demonstrated through the staged native personal-wiki package,
  relevant skills and design note updated, and native package/catalog regenerated.
