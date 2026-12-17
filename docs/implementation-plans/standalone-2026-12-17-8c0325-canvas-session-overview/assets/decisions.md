# Decisions

- **DEC-1 — Preserve the read-only owner boundary (REQ-1–REQ-3).** The existing
  [canvas design](../../../design-notes/architecture/planning-execution-canvas.design.md) and
  historical `559ac3 — planning-and-execution-canvas` distinguish observation, journal, checklist
  and accepted work. The native App reading its own status does not change those sources. No
  starting, waking, editing, approving, answering, storing telemetry, or exposing question text.
- **DEC-2 — Independent status on open (REQ-1, REQ-2).** The placement selection is "Show status
  on open." The confirmed plan-local extension is automatic discovery of the *viewing session's*
  visible coordination tree from the offered App snapshot, distinct from the existing restricted
  run-worker projection. Filter before counting, retaining or rendering. No run inference, host
  permission change, bulk data persistence, or cross-host fallback. Retain the existing manual
  refresh and visible-only auto-refresh defaults (1/2/5/10 minutes, one minute initially, off
  available), with separate source availability. Push is not required.
- **DEC-3 — Native plugin and narrow proof (REQ-1, REQ-2).** The repository's native-plugin rule,
  provider/refresh controls and existing loopback security boundary govern this change. Use the
  same plugin, route and renderer stack. No dependency, storage, schema or authentication change
  is needed. Prove the first slice in a packaged fixture, then qualify packaged App behavior in
  one local walkthrough using an authorized native install, not the scratch probe or a locally
  injected fallback. No plan PR/publication, merge or deployment is included.
- **DEC-4 — Compact, distinct presentation (REQ-3).** Replace the existing viewing/agent
  disclosure, not the execution journal, plan contents or progress. App children and runtime
  agents are different entities. Duration is labeled per source and actual reported credits are
  shown with completeness; no estimates or double-counting. Visual style within a responsive,
  text-labeled card or compact-row presentation is delegated; longer details remain on demand.
