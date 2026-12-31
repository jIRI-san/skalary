# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Make it easy to ask Copilot about a passage or request an action on it without leaving the
document reader or manually copying the quote and its source into chat.

## Desired outcome

Use the same **Ask Copilot** interaction in Planning and execution's **Plan docs** and **Wiki Overview**.
The typed message, short source label, and Copilot's response appear in the current conversation.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning conversation, 2026-12-31.
- Request summary: provide a convenient way to ask questions about plan documents, with the same
  feature in the wiki canvas.
- Confirmed follow-up: the operator broadened this to action requests, especially for wiki notes,
  and chose a compact chat message without changing Ask Copilot, the composer, or the preview.
- Confirmed interpretation: use the same select, compose, and send interaction in both readers
  for one-off requests, not comment threads. Chat shows the typed message followed by a short
  filename label; Copilot also receives the exact excerpt and full provider source as reference data.
- Scope: open Markdown in Plan docs and the displayed note, meeting note, or guide text in Wiki
  Overview's Wiki reader. Linked originals, attachments, task and brief views, and editor forms
  are not included.
- Needed outcome: contextual requests reach the current session on both surfaces. A separate
  editor, manual copy/paste, or a new chat is not an equivalent substitute.
- Confirmed delivery bounds: show the selected excerpt and source while composing, queue behind
  existing work, and do not send a draft under a different document identity.

## Success signals

- Select a requirement in Plan docs and ask what it covers; the conversation receives the question,
  quote, and source without manually copying any of them.
- Request a checklist based on a wiki passage with the same interaction. Sending passes the
  passage and source without sending the rest of the note or changing it.

## Non-goals

- Persistent threads, inline answers, and replies or resolution in the canvas.
- Document-level chat without a selection, cross-session routing, background sends, and new provider
  or Office integration.
- Canvas-side document writes or authority to approve plans, change criteria, discover vaults, or
  migrate data. Requests can ask Copilot for edits; the owning session still applies its normal permissions.
- Native attachment chips or a new handoff to the App composer.

### Delegated discretion and deferred choices

- Implementation discretion: choose layout, key handling, and conservative payload caps
  within the reader's current behavior and the bounds in DEC-1 through DEC-3.
- If live host testing cannot deliver through the owning session, return the affected behavior to
  the plan owner for a scope decision. Do not replace it with a different conversation or a silent
  fallback.

## Definition of done

- Both readers meet REQ-1 and REQ-2, with focused fixture evidence and a local App walkthrough of
  contextual delivery and compact display.
