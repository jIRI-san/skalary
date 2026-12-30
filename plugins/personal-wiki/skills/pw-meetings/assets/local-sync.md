# Local App meeting sync

## Set up only after approval

This package never creates a job. Leave it off until the operator explicitly approves an
App-local job and the company authorizes unattended Work IQ processing and local retention.
Record the approved work root and vault ID from `/pw-config` and the approved Work IQ account
ID, named time zone, and permitted artifact kinds (`aiInsight` and/or `transcript`). Read
permissions are limited to that account's profile, ordinary Outlook calendar, exact Teams
occurrence and approved artifact content. No tokens or drafts belong in the automation prompt.
Work vault selection is not approval; never rebind a changed root or account automatically.

In the Copilot App **Automations** view, configure a job in the **Local** environment with the
enabled `personal-wiki` and Microsoft Work IQ packages. Use `0 */4 * * *` (five-field cron,
machine local time). Put `/pw-meetings scheduled-visit` plus the fixed approved root/ID,
account, zone, and capabilities in the prompt so every fresh run has the same scope.
Keep the job disabled until the operator verifies in that Local scheduled environment that it
can load the native skill, use the expected account and read-only tools with real policy
approval, access only the intended local destination, and avoid overlapping provider work.
Do not enroll or sign in an account from the job. Fixture visits do not qualify the App
host, tenant, provider API, or live unattended operation.

The job depends on the local App/machine being available. After a gap it reads one recent
window, not one visit per missed tick. If no visit has succeeded yet, carry forward a
recorded incomplete window, clipping catch-up to the most recent 24 hours. An initial
visit with no history reads four hours. There is no cloud, OS-scheduler or timer fallback.
The host may spend credits to start a visit; the helper makes no model calls.

## One admitted visit

Use the packaged `Invoke-PersonalWiki.ps1` with fixed approval parameters on every action:
`-WorkScopeApproved -ExpectedVaultRoot '<approved root>' -ExpectedVaultId '<approved ID>'
-ExpectedAccountId '<approved Work IQ account ID>' -TimeZone '<zone>'
-ApprovedArtifactKinds '<approved kind>',... -SyncAt '<actual start as ISO with offset>'`.
Use one actual visit timestamp throughout. The approval witness is not authorization.
No `From` or `Until` override and no `SelectIds` or `DismissIds` are allowed on this route.

1. Call `PrepareScheduledSync` **before any provider call**. Stop on a changed or missing
   destination or approval. Keep the assigned `WindowId` and use its `From`/`Until` for one
   calendar query. Check the scheduled-session tool grants and verify the authenticated `/me`
   ID against the approved account before reading the calendar or any artifacts. Use only
   the installed, documented Work IQ read routes in the main skill. On missing capability,
   access denial or identity mismatch, stop provider work; show the blocked reason and
   prepared `LastSuccess`. Never activate sign-in or use another account.
2. `ScreenScheduledCalendar -ExpectedWindowId '<WindowId>' -CalendarJson '<JSON>'` uses the
   same calendar projection as manual review. Read only the returned `Occurrences`.
   A returned opaque `evidenceRevision` may be included in the projection only when an
   authoritative, low-cost provider signal covers **both** occurrence-specific attendance
   and artifact evidence. A calendar `changeKey`, matching IDs/times, a shared link or guessed
   revision is not such evidence. If the deployed route cannot prove it, omit the field;
   unresolved work is rechecked within the visit cap. Already-filed records and operator
   dismissals stay settled regardless; skipping them makes no source-freshness claim.
3. Pass the same window and calendar and the scoped artifact projection to
   `InspectScheduledEvidence -ObservationJson '<JSON array>'`. Check only approved artifact
   kinds and stop without fallback on policy denial. For unknown attendance, record review
   metadata without reading substantive content. Eligible occurrences may include an explicit
   prior selection that resolved the attendance gate, not permission to read denied content.
   Read substantive evidence only for eligible candidates, with the same exact-occurrence and
   no-raw-persistence requirements as manual filing. Recheck destination admission before
   further provider calls when it may have changed.
4. Route against `ListTopics -Scope Work` with the approved root/ID. Do not invent a topic.
   For each eligible candidate, project `{"id":"<candidate ID>","topicId":"<topic ID>","draft":{...}}`
   using the manual record draft fields, or `{"id":"<candidate ID>","topicId":null}` for a
   genuinely unclear topic. When `SelectedTopicId` is present, use that saved review choice;
   if it is unavailable, report it and omit the route rather than guessing another.
   A missing read, denied artifact or missing source is not topic
   uncertainty. Report the reason and omit the route so coverage is incomplete. If rerendering
   the scoped observations with a returned source URL, inspect the final projection again
   before submitting its `InputId`. Do not draft for skipped, dismissed or unknown-attendance
   occurrences. Call `CompleteScheduledSync -ExpectedInputId '<InputId>' -RoutingJson '<JSON array>'`
   with those same receipt arguments, using `[]` for no classifications.
5. Lead with the actual window and coverage, including blocked artifacts, unprocessed occurrences,
   clipped catch-up, and `LastSuccess`. `complete` means the admitted window was evaluated,
   not that every meeting was attended or that unknown topics were resolved. An incomplete
   or blocked visit does not advance `LastSuccess`. Do not retry a stale window automatically,
   add external notifications, or send work content outside the approved vault.

## Separately approved Teams Saved/Reminders coverage

Meeting approval does not approve these sources. Changing an existing job to add
them requires separate approval. For a visit already approved for explicitly named Teams sources, call
`ReportScheduledTeamsCoverage -Scope Work` with the same approved work root/ID, work
approval witness and expected account ID, and `-ApprovedTeamsSources 'saved','reminders'`
restricted to the actual approval. Pass any applicable already-known source denial with
`-DeniedTeamsSource`; do not probe for it.

Report the status of each approved source. The pinned Work IQ contract has no verified
collection read for these sources, so this report is blocked (`unsupported`, or `denied`
where applicable), not empty or complete. It performs no read, does not prompt or request
links, and does not write or advance any Teams or meeting checkpoint. Keep the meeting
result separate. Offer the exact-link alternative only in a later approved interactive
[Teams intake](../../pw-tasks/assets/teams-intake.md), never after a denial.
