# Intent

<!-- Summarize intent in neutral, professional language. Omit chat excerpts and sensitive details. -->

## Goal

Make it easy to ask Copilot about a passage without leaving the document reader or manually copying
the quote and its source into chat.

## Desired outcome

Use the same **Ask Copilot** interaction in Planning and execution's **Plan docs** and **Wiki Overview**.
The answer appears in the current conversation.

### Operator request summary and confirmed interpretation

- Non-sensitive source/date: operator planning conversation, 2026-12-31.
- Request summary: provide a convenient way to ask questions about plan documents, with the same
  feature in the wiki canvas.
- Confirmed interpretation: use the select, compose, and send interaction on both
  readers. It sends a one-off question, not a comment thread or edit request.
- Scope: open Markdown in Plan docs and the displayed note, meeting note, or guide text in Wiki
  Overview's Wiki reader. Linked originals, attachments, task and brief views, and editor forms
  are not included.
- Needed outcome: contextual questions reach the current session on both surfaces. A separate
  editor, manual copy/paste, or a new chat is not an equivalent substitute.
- Confirmed delivery bounds: show the selected excerpt and source while composing, queue behind
  existing work, and do not send a draft under a different document identity.

## Success signals

- Select a requirement in Plan docs and ask what it covers; the conversation receives the question,
  quote, and source without manually copying any of them.
- Ask about a sentence in a wiki note with the same interaction, without sending the rest of the
  note or changing it.

## Non-goals

- Persistent threads, inline answers, and replies or resolution in the canvas.
- Document-level chat without a selection, cross-session routing, background sends, and new provider
  or Office integration.
- Document writes, plan approval, criteria changes, and vault discovery or migration from the question
  interaction.

### Delegated discretion and deferred choices

- Implementation discretion: choose layout, key handling, and conservative payload caps
  within the reader's current behavior and the bounds in DEC-1 through DEC-3.
- If live host testing cannot deliver through the owning session, return the affected behavior to
  the plan owner for a scope decision. Do not replace it with a different conversation or a silent
  fallback.

## Definition of done

- Both readers meet REQ-1 and REQ-2, with focused fixture evidence and a local App walkthrough of delivery.
