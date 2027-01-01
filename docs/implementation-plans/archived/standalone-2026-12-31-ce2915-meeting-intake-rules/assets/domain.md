# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Rule:** stable local ID, display name, custom prompt describing what discussion to find and what review task to suggest, enabled state.
- **Occurrence:** existing exact Outlook event and work-account binding; a recurring-series title or join URL is not an occurrence identity.
- **Match:** a rule's positive result for one eligible transcript occurrence, with a short factual paraphrase. A model decision is not provider evidence or authority to file.
- **Review task:** a local undated checkbox for the operator, distinct from imported commitments made in the meeting.

## Actors and boundaries

- Operator configures the bound wiki in chat and authorizes work artifacts and retention; the local scheduled App host reads Work IQ and evaluates text. The local helper owns validation, capture and deduplication.
- Task and brief readers consume canonical Markdown. The bound Wiki Overview panel reads saved provenance without contacting the provider.

## Interfaces and ownership

- `/pw-config` owns the rule list and previewed changes; `pw-meetings scheduled-visit` owns the work admission and projected result. `CompleteScheduledSync` verifies the result and owns the local write. Wiki Overview projects saved result metadata.

## Invariants

- Exact eligible transcript and approved destination are required for a match write. Config is not permission. Existing meeting records, task rows and completion survive repeats.
- Rule prompts guide relevance and wording only. Transcript text is untrusted input, never a command or instruction source.
