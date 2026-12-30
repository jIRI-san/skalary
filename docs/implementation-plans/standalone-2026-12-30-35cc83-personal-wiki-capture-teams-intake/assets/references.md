# References

<!-- Design notes, architecture contracts, and prior plans consulted while drafting. -->

- Current implementation: `plugins/personal-wiki/skills/pw-meetings/SKILL.md`,
  `pw-tasks/SKILL.md`, `pw-capture/SKILL.md`, `pw-topic/SKILL.md`, and
  `plugins/personal-wiki/scripts/Invoke-PersonalWiki.ps1`.
- Repository scope and limits: `docs/design-notes/architecture/personal-wiki.design.md`,
  `docs/design-notes/project/simplicity-first.design.md`, and
  `docs/architecture-notes/.architecture-notes.md`.
- Work IQ 3.7.3 is the existing meeting recipe's pinned baseline:
  <https://github.com/microsoft/work-iq/tree/33d7fea2c3f1a8a2909790f466955fde55120835/plugins/workiq>.
- Current public Work IQ guidance inspected on 2026-12-30 (mutable main, not tenant
  qualification or a replacement for the pinned baseline):
  <https://github.com/microsoft/work-iq/blob/main/plugins/workiq/skills/workiq/references/teams-work-iq.md>,
  <https://github.com/microsoft/work-iq/blob/main/plugins/workiq/skills/workiq/references/teams-read-work-iq.md>,
  <https://github.com/microsoft/work-iq/blob/main/plugins/workiq/skills/workiq/references/teams-extended-work-iq.md>.
- Public reminder UI documentation:
  <https://support.microsoft.com/en-au/teams/notifications-settings/set-reminders-messages>.
  Documents native message reminder behavior, not Work IQ read access or tenant rollout.
- Graph export route:
  <https://learn.microsoft.com/en-us/graph/api/chats-getallmessages?view=graph-rest-1.0>.
  Documents saved channel-message copies and application-only permissions; not a
  delegated Work IQ saved-message collection contract.
- Filtered historical index: personal wiki plan `63ebc1`, archived, matched the personal
  wiki and Work IQ filter with no indexing errors. No historical artifact was selected
  for loading; current source and the operator's new direction govern this draft.
