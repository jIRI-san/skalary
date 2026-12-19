# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 - Default eligibility and limits (REQ-1).** The operator selected default-on eligibility,
  with explicit local selection allowed for unknown origin. Known automation is excluded. Positive
  trusted human-owner provenance may admit feedback, not authorize effects; without that evidence,
  use the existing picker. Bind selection to the current PR and revision. No project-wide owner
  configuration, provider-side acknowledgment, new auth/dependency or retained provenance store.
- **DEC-2 - Reply and effect boundary (REQ-2).** Use the skill's existing edit and publication
  contracts, documented in `process-pr-comments.design.md`. Normalize `GHC: ` before the exact
  reply preview; it changes visible presentation, not authority, routing or deduplication.
- **DEC-3 - Delivery order and ownership (REQ-1/2).** Deliver this plan before `18c70c`. Leave its
  confirmed criteria, runtime, waiting pilot and provider ownership unchanged here. Reuse
  `test:PersonalFactory.InteractiveReview` at the later integrated source rather than rebuilding
  the skill behavior in the factory update. No installation or live provider writes during proof.
