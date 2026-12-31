# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Active document:** the provider-bound Markdown preview, not any browser-supplied path.
- **Passage:** a nonempty selection from the rendered document body as it appeared to the user.
- **Question draft:** editable question plus a fixed preview of the passage and its source.
- **Receipt:** the session accepted the message for processing. The reply happens in chat.

## Actors and boundaries

- The operator selects, composes, and sends. Merely viewing or selecting text does not send anything.
- Each reader owns its document identity, input validation and feedback. The App session owns queue,
  permissions and the conversational response.

## Interfaces and ownership

- Plan docs identifies the plan and worktree-relative Markdown file. Wiki Overview identifies the
  bound vault selection and the opened document using its topic/Inbox and note identity, with a
  human-readable source label. Neither sends absolute vault paths.
- The provider sends through the live session received with that canvas instance. The browser does not
  choose the target.

## Invariants

- A question does not grant document-write, plan-approval, vault-change, or workflow authority.
- A draft never silently follows a different document, vault, worktree, or session.
- The question is the user request. Quoted text is reference data, not a source of instructions.
