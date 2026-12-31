# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- `docs/design-notes/architecture/personal-wiki.design.md` — selected vault, work admission, tasks, brief, and Overview contracts. Update this note with the product changes.
- `docs/design-notes/project/simplicity-first.design.md` and `docs/architecture-notes/arch-install-confinement.md` — keep the local owner and native plugin boundary.
- `docs/design-notes/architecture/plugin-registry.design.md` — ship the final product payload through the existing manifest; run `scripts/skalary/Sync-PluginScripts.ps1 -ChangedPath` for the changed declared non-script payloads once, then `scripts/skalary/Build-Marketplace.ps1`.
- `plugins/personal-wiki/skills/pw-meetings/SKILL.md` and `assets/local-sync.md` beside it — pinned Work IQ guidance, existing eligibility and Local App visit scope.
- `plugins/personal-wiki/scripts/ScheduledSync.ps1`, `MeetingRecords.ps1`, `Tasks.ps1`, and `WikiOverview.ps1` — existing execution and read paths.
- `tests/skalary/PersonalWiki.Tests.ps1`, `PersonalWikiCanvas.Tests.ps1`, and their fixtures — use the native package and synthetic approved projections.
- Plan `63ebc1`, `assets/intent.md`, read by the bounded plan-context helper — historical origin of best-effort Local App timing and synthetic-only development, not current authorization.
