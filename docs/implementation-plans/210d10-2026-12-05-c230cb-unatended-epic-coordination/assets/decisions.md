# Decisions

No implementation decisions are confirmed.

- Requested entry point: `/unatended`, preserving the operator's spelling.
- Open run-delegation choice, presented December 5, 2026:
  1. **Confirm once per run (Recommended)**: record epic, concurrency, delegated
     choices and merge permission upfront; reuse already-explicit authorization,
     then proceed without routine prompts.
  2. **Require separate merge approval**: coordinate and implement unattended,
     but leave completed branches pending approval.
  3. **I need more details**: explanation, not selection.
  The tool reported that the operator was unavailable. The recommendation is not
  approval; keep this choice pending for the normal `/cip` conversation.
- The planning request does not itself grant this future skill publication,
  merge, deployment, issue-close or human-checklist authority.
