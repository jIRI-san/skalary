# Decisions

<!-- Key decisions made during planning — one bullet per decision. Extended rationale goes in assets/decisions/<topic>.md. -->
<!--
For relevant proposed change impacts, record applicable limits with source/owner and operator-selected
plan bounds in DEC-N entries. State implementor instructions and alternatives; examples are not bans.
A feature request or final plan confirmation cannot silently override a separately owned project limit.
-->

- **DEC-1 (confirmed):** Extend existing topics
  into projects through optional bindings to one or more repositories. The operator
  selected this approach over a separate project layer. Reuse topic storage and
  navigation; existing topics without bindings keep their behavior.
- **DEC-2 (existing sourced boundary, not a new approval):** The personal wiki design
  note separates personal and approved work vaults. Repository detection proposes a
  topic within the selected scope; it does not grant work-data processing or retention
  permission. Native distribution and local reuse follow the repository's simplicity
  rule. New implementation promises and any exceptions need final planning review.
- **DEC-3 (confirmed):** Attempt supported Work IQ
  saved-message and native message-reminder reads first. The operator selected explicit
  message links as the fallback when automatic enumeration is unavailable. During an
  interactive import, explain source-specific limitations and request selected links,
  retry later or cancellation. Local task viewing does not trigger provider reads or
  link questions. An already approved scheduled visit reports a blocked source without
  waiting for input; offer the fallback on a later interactive intake request. Exact
  message links do not establish reminder dates. Do not invent dates, saved membership
  or complete coverage. Permission denial stops the affected read, not a bypass through
  another route.
- **DEC-4 (confirmed):** Save both selected generated
  files and selected conversation-only explanations. For the latter, create a Markdown
  document from the selected explanation, not a whole conversation export. Include its
  available attachments. The operator selected this over requiring an existing file.
  Ask for clarification when the selected content is ambiguous.
- **DEC-5 (confirmed):** On no repository match or
  several matching topics, ask for a destination before saving. Offer existing top-level
  topics in the selected vault and Inbox, including topics without repository bindings.
  An explicit destination overrides detection for that save. Selecting a destination
  does not add a repository binding or create a topic.
- **DEC-6 (confirmed preservation behavior):** Copy original generated files without
  format conversion and store selected conversation explanations as Markdown. Include
  the explicitly associated, available attachments and use local relative links where
  the selected Markdown allows it. A missing primary file or declared unreadable
  attachment produces an explicit incomplete result; ask whether to exclude the
  unavailable attachment rather than claiming a complete save. Preserve existing
  captures and hand edits: an unchanged bundle returns its existing link; changed
  content creates a new capture instead of overwriting an earlier one.
- **DEC-7 (confirmed source and task behavior):** Treat saved messages as source-linked
  review tasks, not proof of commitments by message authors. A supported reminder date
  may supply the local task due date in the selected named zone; a message link alone
  supplies no reminder date. Preserve the supported original reminder timestamp in
  source metadata, without notification delivery. Deduplicate by account and returned
  message identity; represent a saved/reminded instance of the same message once.
  Reimport preserves local completion and edited text/dates. Removing a source save or
  reminder does not delete or complete a local task.
- **DEC-8 (confirmed proof and delivery bounds):** Use native package fixtures, synthetic
  provider projections and focused tests for development acceptance. Demonstrate the
  available automatic route only against a documented supported contract; otherwise
  prove explicit capability reporting and exact-message-link intake. Synthetic success
  does not claim tenant access, App discovery or actual reminder/saved enumeration.
  Real work processing and retention, source expansion of an existing local job, and
  live qualification need their existing approvals. No account connection, app
  registration, broader export permissions, new schedule, installation, publication,
  merge or deployment follows from confirmation of this plan.
- **DEC-9 (sourced implementation bounds):** Prefer local reuse inside the native
  personal-wiki package under `ARCH-Install-Confinement` and the simplicity-first design
  note. Confirmed plan bound: no new runtime packages, service or database. Extend the
  existing topic metadata without changing legacy topic headers or requiring a bulk
  migration. Scope binding remains explicit and work roots remain outside Git under the
  personal-wiki design note. A conflicting dependency or required boundary change
  returns to scoped planning rather than being silently substituted.
- **DEC-10 (confirmed repository identity):** Match an explicitly configured repository
  identity against the active checkout's origin remote, treating equivalent ordinary
  SSH/HTTPS forms and a trailing .git consistently. Use host plus repository path, not
  checkout folder names; worktrees of one repository resolve identically. Do not retain
  credentials from remote URLs. Missing or unsupported remotes use DEC-5's picker.
  Compare within the selected vault; binding a repository to multiple topics remains
  an explicit ambiguous match, not a first-match rule.
- **DEC-11 (confirmed planning agreement):** The operator confirmed REQ-1 through REQ-5
  as Must together with intent, risks, source limitations, functional alternative and
  selected bounds on 2026-12-30. Must stays required until operator revision. Should decisions
  belong to the existing execution orchestrator; Could decisions belong to the
  implementor. An alternative or omission needs an explicit confirmed acceptance
  branch, reason and notification; a priority alone permits no omission or boundary
  exception. Single PR is the default shape, not publication permission.
