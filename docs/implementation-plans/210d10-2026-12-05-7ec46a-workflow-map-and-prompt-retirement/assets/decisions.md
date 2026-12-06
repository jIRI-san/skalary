# Decisions

- **DEC-1 (inherited, epic `210d10`):** Retire prompt-file entry points and the four aliases; preserve
  supported workflows in native skills. `/uan`'s ADR behavior keeps its architecture owner. `/cr`,
  `/dr`, and `/design-notes` stay. Reaffirmed in the child criteria confirmation on December 5, 2026.
- **DEC-2 (confirmed December 5, 2026):** Add one current workflow map to the existing operator guide. Keep the
  retirement mapping in this design, not an operator dependency on historical shortcuts. Existing
  indexes, manifests, skill routes and provider/human ownership remain authoritative. Distinguish
  existing compaction and bounded config apply from explicit ADR harvest and provider effects.
- **DEC-3 (confirmed December 5, 2026):** Route a requested architecture finalization or identified finalized plan to
  its existing harvest operation. Refuse before invoking the helper when the plan is missing,
  ambiguous or not finalized. Pass the chosen folder and consumer root to the bundled helper.
  Harvest discrete records only; no summary conversion, automatic CI integration or promotion.
- **DEC-4 (confirmed December 5, 2026):** Validate the exact candidate without publishing or editing
  user profiles. A fixture is package proof, not live host proof. Return an unqualified supported
  route to the operator rather than narrowing support or adding a fallback. No execution mode,
  or review layers were selected at the initial child confirmation; the later scoped unattended
  finish is recorded in DEC-5. Criteria confirmation itself grants no implementation, native-source
  approval, execution-mode selection, publication, push or merge authority.
- **DEC-5 (confirmed December 6, 2026):** Unattended finish is `local-work`, ending with local
  implementation and evidence; no PR is included. Delegate only reversible implementation choices
  within confirmed criteria, including routine file and test organization. Criteria or supported-host
  changes and shared-environment changes are not delegated. Publication, push, merge, deployment,
  issue closure and human-only plan steps remain operator-only. Any criteria, supported-host or
  shared-profile change stops for separate operator approval. This decision grants no publication,
  push, merge, deployment, issue-closure or human-step authority.
  The publication, push and merge boundary applies to delivery of `7ec46a`, including its parent
  coordinator and child/workers; it does not change authority for unrelated parent work.
