# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- docs/design-notes/.design-notes.md and docs/architecture-notes/.architecture-notes.md.
- docs/design-notes/project/simplicity-first.design.md.
- docs/design-notes/architecture/personal-wiki.design.md, boundary table.
- docs/design-notes/architecture/plugin-registry.design.md, native source layout and release tooling.
- docs/design-notes/architecture/plan-workflow.design.md, planning agreement and confirmation.
- docs/architecture-notes/arch-install-confinement.md.
- docs/architecture-notes/arch-direct-workflow.md, Git-backed planning/evidence contract.
- plugins/personal-wiki/scripts/Invoke-PersonalWiki.ps1:424-482, topic matching/creation;
  587-627, Inbox move; 919-981, capture routes; 984-997, save; 1089-1112, manual meetings.
- plugins/personal-wiki/scripts/DocumentCapture.ps1:136-243, content validation and deduplication.
- plugins/personal-wiki/scripts/MeetingRecords.ps1:91-145, repeat protection, saved topic and draft.
- plugins/personal-wiki/skills/{pw-save,pw-capture,pw-file,pw-topic,pw-meetings}/SKILL.md.
- tests/skalary/PersonalWiki.Tests.ps1, staged native-package fixture and existing typed test IDs.
- scripts/skalary/Run-UnitTests.ps1, focused selectors and supervised timeout.
- Filtered Get-PlanIndex lookup on 2026-12-31 found archived plan ea7639
  (project-wiki-hierarchy), intent-only match; no indexing errors. Its bounded summary
  concerns automatic project capture organization. No historical artifact was selected
  or loaded and no prior criteria are treated as current approval; current source and
  this operator's explicit-path request govern this change.
