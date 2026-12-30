# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Create one native Skalary plugin that captures and retrieves a personal, topic-based Markdown wiki in a user-selected local folder, with a default under the user's home folder.

## Desired outcome

Make it easy to capture a link once and find it later, and to turn selected recent work meetings into a useful, source-linked record rather than a transcript archive.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning conversation, 2026-12-30.
- Request summary: create topics, file links by meaning with short summaries, and search without routine AI spend. On request use Work IQ with Outlook and Teams to file attended meetings, source-linked personal action items with stated dates, and relevant ideas raised in discussion.
- Confirmed interpretation: use plain local search first; use Copilot for deeper search only when explicitly asked, including when plain results are unsatisfactory. Present candidates with uncertain attendance for review before importing them. Scheduled jobs are best-effort while the local Copilot App is available.
- Scope/exception: no live Work IQ testing in the development environment. Use published documentation and synthetic fixtures; the operator later decides when to qualify the integration in an approved work environment.
- Needed outcome and acceptable simpler alternatives: plain Markdown and a local search helper are sufficient storage and retrieval foundations. A bounded, explicit Copilot pass supplies meaning-based retrieval; an embedding runtime and rich UI are not needed.
- Optional improvements: weekly review, linked decision notes, and separately requested Outlook thread capture. Proposed limits for review: separate approved work storage, bounded deeper-search context, and evidence-only import.

## Success signals

- A new topic and captured link are readable in ordinary editors; exact and paraphrased lookups can find the saved reference through their respective modes.
- A repeated fixture import leaves one meeting note and preserves edited task state, with source links and no fabricated owner or date.
- A scheduled fixture visit auto-files clear meetings once and queues uncertain ones. The overview shows local wiki content, review decisions and due-date views; a morning brief uses the same tasks without AI synthesis.

## Non-goals

- No always-on host, Microsoft 365 mutations, mailbox-wide ingestion, cloud sync, hosted indexing, or required editor integration.
- No role for a workshop unless an unresolved search-quality or portability question requires a runnable comparison.

### Delegated discretion and deferred choices

- Implementor chooses private file and helper details within the observable promises in the criteria.
- The operator owns live Work IQ qualification. Real import stays disabled until approved processing/storage and the connected capabilities are verified; local and synthetic work can finish independently.

### Planning follow-up: schedules and overview

- Source/date: operator planning conversation, 2026-12-30.
- Request summary: add recurring meeting intake that automatically files clear matches and queues uncertain cases for review; produce a morning task summary for today and through Friday; offer one Copilot canvas for browsing wikis, reviewing meetings, and seeing daily/weekly tasks.
- Disposition: operator selected scheduling while the local App is available, not a company-managed always-on host. See DEC-6 and REQ-5 through REQ-7. The four-hour default and weekday morning time remain proposals for final confirmation. No automation or canvas setup is authorized by the draft.

### Planning follow-up: vault setup

- Source/date: operator planning conversation, 2026-12-30.
- Request summary: make the storage location explicit, allow an alternate local folder, and provide a skill for setup and later configuration.
- Confirmed interpretation: `/pw-config` offers the home-folder default, shows current settings, and changes the selected vault only on explicit confirmation. Switching vaults does not migrate notes or redirect an approved work job. See DEC-10, REQ-1 and REQ-5.
- Deferred: importing arbitrary Markdown directories, automatic data migration, and multiple simultaneous personal vaults.

## Definition of done

- The native package, personal wiki and local overview are usable; work import and job behavior are exercised against fixtures, with live tenant and unattended capability gaps reported as unqualified.
