# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Turn Teams discussion that matches personal interests into useful review reminders in pwiki.

## Desired outcome

Define named prompts in wiki chat. On an approved meeting sync, identify matching discussion in eligible transcripts and put a short, source-linked explanation beside each review task. See which rule matched which meeting in Wiki Overview.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning conversation, 2026-12-31.
- Request summary: support multiple custom prompts that surface interesting points from long meeting transcripts and generate review tasks available in the morning. Configure through chat and show rule-to-meeting attribution in the canvas.
- Confirmed interpretation at approach selection: use named rules managed through `/pw-config`, not the automation prompt. The output is a review task with a short note, not a claim that the operator accepted a commitment during the meeting.
- Scope/exception: the existing approved Local App meeting sync and next generated weekday brief; no guaranteed delivery if the job or App did not run in time. Existing calendar, attendance, transcript, and vault approval boundaries remain.
- Needed outcome and acceptable simpler alternatives: a short note attached to each canonical task is sufficient instead of a separate wiki note. A plain read-only list in Meeting review is sufficient for attribution.
- Confirmed planner-proposed bounds: one task per stable rule and exact occurrence, leave edited/completed tasks alone on repeats, keep the rule name saved at match time, and skip historical replay.

## Success signals

- Two enabled rules can match the same new occurrence and generate distinct review tasks; unrelated discussion produces none.
- An undated review task written before the weekday brief appears in that brief; the canvas shows the meeting and rule that produced it.

## Non-goals

- No rule editor in canvas, standalone note destinations, new job or provider integration, retrospective transcript scan, publication, external notification, or Microsoft 365 write.
- No transcript archive, transcript excerpt or raw model response persisted, inferred due date, arbitrary rule action, new scheduling guarantee, or live work-account setup during implementation.

### Delegated discretion and deferred choices

- Within confirmed behavior, the implementor chooses private file and helper names and modest bounds on text length and result count. Reuse the existing package, config preview/confirmation, sync visit and vault/task formats.
- Real App/tenant qualification belongs to the operator before enabling the feature for work. Synthetic fixtures do not establish transcript availability or live model relevance. Keep the rule path off when unqualified.

## Definition of done

- Packaged fixtures prove the approved path, ordinary intake remains usable without rules, and the documentation distinguishes fixture proof from real account and scheduler prerequisites.
