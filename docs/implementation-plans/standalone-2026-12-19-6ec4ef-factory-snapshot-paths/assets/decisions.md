# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1: Explicit input and no compatibility branch.** Require `testDelivery.buildContextPath`
  for opted-in live test delivery: `.` or a canonical slash-separated relative Git path. Reject
  ambiguous/rooted/traversal paths, `.git` aliases and unsupported filesystem names. Validate
  syntax at admission; validate tree membership and type after merge. Pin in `originalRequest`
  with the current configuration/command hashes. Update both starter configs and in-repo fixtures;
  loopback uses `application` without operator config. Existing checkpoints with missing live
  selection are not migrated. Source: direct operator clarification and direction selection.
- **DEC-2: One tracked export and unchanged builder contract.** Export the selected verified
  tree via local Git, with no developer or temporary linked checkout and no fetch or conversion.
  Admit only regular tracked files; stop on an unsupported tree or identity mismatch. A missing
  field or rejected context cannot fall back to another path. Keep the existing digest/store
  layout and builder payload, human merge, operation IDs and test-only boundaries. Source:
  operator direction and `ARCH-Factory-Loop`; touch only its applicable snapshot interface note.
- **DEC-3: Local-only authorized effects.** Use disposable real Git and existing offline adapters,
  ordinary focused runner limits, and no extra dependency. No Qz changes, runtime start, GitHub
  Actions, cluster/registry effects, publish, push, installed-copy edits, or import of new work
  into provider configuration. Source: operator local-only constraint and coordination handoff.
- **DEC-4: No extra machinery or qualification.** No migration tooling, generalized export framework,
  schema-version bump, durable operation, or new adapter contract. Archived Qz pilot and integration
  plans do not control this scope. Source: repository Simplicity First, current factory-loop contract,
  and explicit operator limits.
