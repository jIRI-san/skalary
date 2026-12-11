# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->

- Epic decision, 2026-12-10: operator confirmed the five-child cut in 244119 - skill-evolution.
  The clarified "per-query plugin" request means repository-owned deployment/telemetry/acceptance
  integration through the existing factory boundary. It has no sibling prerequisite.
- Preserve the generic loop and consumer-owned adapters; do not introduce a plugin per query,
  new orchestration framework or provider catalogue. Simulated behavior is not live qualification.
- The first consumer/provider, supported operations and demonstration authority await `/cip`.
  Human merge and artifact-specific production gates remain unchanged; no provider effect is approved.
