# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Extend the native personal wiki with Teams-derived task intake and durable capture of
agent-generated documents and attachments, using repository-bound topics as projects.

## Desired outcome

Keep generated guides discoverable alongside project knowledge and include explicitly
saved Teams items in the local task workflow.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning request, 2026-12-30.
- Request summary: use Work IQ for Teams meetings; extend task intake to saved Teams
  messages and reminders; support saving generated documents with their attachments;
  associate projects with one or more repositories and detect the destination from the
  source repository.
- Confirmed interpretation: the operator selected extending existing topics with
  repository bindings instead of introducing a separate project entity. Attempt supported
  automatic Work IQ intake first; use explicit message links as the selected fallback.
  Save existing generated files and conversation-only explanations; represent the latter
  as Markdown rather than requiring a separate file-generation request.
  When repository routing has no unique match, ask for a destination and offer existing
  top-level topics plus Inbox; unbound topics are included.
- Scope/exception: the operator confirmed the final planning agreement and all five
  requirements as Must on 2026-12-30. Actual provider capabilities remain unverified. The reminder
  feature means the native Teams message reminder visible in preview builds, not a bot
  or a Planner task. The operator permits skipping reminders if not publicly available;
  saved messages remain the requested intake source.
- Needed outcome and acceptable simpler alternatives: retain useful generated content
  for later reference and route it by repository. Reuse topics as projects; no separate
  project layer. If automatic enumeration is unavailable, an interactive import asks for
  selected message links; scheduled visits report the limitation without waiting for input.
- Optional quality improvements and consequential planner-added precision: the operator
  confirmed the planner's proposed
  title/summary discovery in the existing overview/search; preservation and duplicate
  behavior; review-task semantics; supported reminder dates; and synthetic rather than
  live provider acceptance. DEC-6 through DEC-10 and REQ-1 through REQ-5 make these
  choices explicit in the final joint confirmation; they are now part of the agreement.

## Success signals

- A saved generated guide remains readable with its available attachments and can be found
  under the matching repository-bound topic.
- Supported Teams source items become source-linked local tasks without resetting local
  completion state on repeated intake.

## Non-goals

- No implementation, live account connection, work-data processing, schedule enablement,
  installation or publication is authorized by this planning conversation.
- No separate project hierarchy in the selected approach; no binary document renderer,
  attachment-content index, whole-conversation archive or automatic external attachment crawl.

### Delegated discretion and deferred choices

- Authorized choice and bounds: planning may extend existing topic metadata for repository
  bindings and reuse the native plugin; selected fallback and picker behavior is recorded
  in DEC-3 through DEC-5. The final criteria are confirmed; private implementation
  choices remain delegated within them.
- Deferred choice, owner, and resolve-or-stop condition: supported saved-item and reminder
  reads remain unverified. Use DEC-3's selected link fallback when enumeration is unavailable;
  stop the affected read on permission denial. If the supported exact-link alternative
  is also unavailable, preserve the affected slice as blocked rather than weakening it.

## Definition of done

- REQ-1 through REQ-5 each meet their confirmed functional acceptance, using REQ-4's
  alternative when its capability precondition holds. Implementation evidence is current
  and scoped; live provider/App qualification remains unclaimed by synthetic proof.
- Planning confirmation is complete; implementation is not started by this confirmation.
