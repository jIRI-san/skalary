# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- **DEC-1 - Advisory identity.** Versions and runtime/plugin fingerprints explain the environment,
  not compatibility. Unavailable observations and changed values warn. Actual resource/capability,
  criteria and product-source checks remain authoritative (REQ-1, REQ-2, REQ-4).
- **DEC-2 - One explicit awareness acknowledgment per run.** Operator selected
  "Acknowledge once per run (Recommended)". Interactive admission records it; unattended admission
  obtains it before starting. Resume reuses it and reports new drift without another question.
  Details/dismissal/absence are not acknowledgment or publication permission (REQ-3).
- **DEC-3 - Reuse records.** Preserve journal header and retain observations/awareness through
  existing events/owner records. No new schema family, compatibility engine, receipt, ledger or
  automatic repair. Extend an existing shape only if needed for unavailable metadata (REQ-1 to REQ-4).
- **DEC-4 - Delivery boundary.** Planning only; no implementation/publication/PR/merge/deployment/
  issue closure requested. Later CI retains existing delivery admission. Update canonical sources
  and bundles with existing generators, never personal installed plugins (REQ-5).
- **DEC-5 - Scope separation.** Byte/version differences are advisory. Actual missing companion
  code, invalid source/root, damaged journal, writer/declaration change, engine switch, criteria
  drift or rejected capability fails. Snapshot revision selects source; it does not demand that
  an installed launcher match its bytes (REQ-2, REQ-4).
- **DEC-6 - Retained container, advisory current observations.** Operator selected
  "Apply fix; retain original container (Recommended)" for F1. Keep original declaration,
  run/session/container, source/criteria/scope and credential/capability authority. Changed image
  selection warns; resume restarts the original container, never a replacement/new image.
  Apply across admission/recovery/acceptance and update affected existing fixtures. A lost
  container requires separate existing admission (REQ-2, REQ-4). No new review or effect grant.
