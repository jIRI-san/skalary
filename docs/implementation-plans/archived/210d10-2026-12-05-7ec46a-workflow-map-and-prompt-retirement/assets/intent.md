# Intent

## Goal

Make Skalary's current workflows and ownership boundaries legible, then retire the redundant prompt
entry points without losing the supported behavior they expose.

## Desired outcome

A current-state operator map and native packages with no prompt-file entry points.

### Selected operator wording and confirmed interpretation

- Source/date: [Epic `210d10`, Goal and Decomposition notes](../../epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md), December 5, 2026, at `fbdca837f29d0807e2e7a06a5dd19f416ac50604`.
- Operator wording as recorded in the epic: “go through all the changes mentioned in the document and prepare a implemenatation plna for them”.
- Confirmed epic interpretation inherited here: Diagram current workflows and boundaries separately from proposed changes. Retire all prompt-file entry points and `/can`, `/uan`, `/cdn`, `/udn`. Preserve their workflows through native skills, including `/uan`'s ADR harvest. Keep `/cr`, `/dr`, `/design-notes`.
- Scope/exception: “All” covers Skalary's publishing source and resulting native packages, not another owner's installed files or other prompt-like instructions. This assignment is planning only; the inherited Git revision is evidence, not approval of runtime sources.
- Child confirmation: On December 5, 2026, the operator confirmed this intent, REQ-1 through REQ-4, risks and DEC-1 through DEC-4 after the final brief, all five selected corrections, and clarification that the native architecture-notes skill/helpers remain and finalized-plan ADR routing is preserved before deleting `/can` and `/uan`. Confirmation was relayed by the coordinating Skalary plugin tuning session. It authorizes this local planning baseline, not implementation, native sources, execution-mode selection or publication.
- Scoped verification revision, confirmed December 6, 2026: the coordinating Skalary plugin tuning session reported the user's direction to finish prompt retirement with focused existing validation instead of further exact-source App/VS Code exercises. This is a coordinator paraphrase, not a verified quotation. The confirmed interpretation preserves the native workflows and package contents, but removes live-host smoke as an acceptance prerequisite. App/VS Code routing parity remains unverified; fixture checks do not prove it. The operator separately authorized local integration of the preserved removal work after focused checks pass; no shared-profile change, push, main merge or publication follows.

## Success signals

- The guide separates current workflows, runtime ownership, advisory outputs and human release gates.
- The seven baseline prompt files are gone from source and no manifest ships a prompt entry point; retained names still reach the intended native workflows.
- An architecture-note caller can update a contract or request harvest from one identified finalized plan. Discrete decisions yield quarantined ADRs; a summary alone yields a zero-ADR manifest. Ambiguous or nonfinalized harvest requests do not invoke the helper.

## Non-goals

- No removal of skill, agent, evaluation, or runtime instructions as a category. No project-local discovery copies, fallback aliases, host hooks, consumer installation cleanup, or generic prompt-framework changes.
- No change to plan/worker orchestration, model routing, review policy, eval platform, canvas, provider integration, or architecture/design-note write permissions.
- No implementation, `/ci`, publication, push or merge in this planning assignment; no epic-index or sibling edits. Integration is separate.

### Delegated discretion and deferred choices

- Confirmed design discretion for later authorized implementation: reuse the operator guide, native workflows, publisher generators and fixture tests. Edit the smallest set of dispatch text and packaging records needed; preserve implemented review scopes, defaults and risk-selected phase/final cadence, along with existing helpers, human gates and native origin.
- Deferred to the coordinating parent/operator: execution authorization and any required native-source or execution-mode decision. Under the scoped verification revision, unavailable live-host discovery proof is a reported limitation, not a request for more host exercises. A demonstrated routing regression still stops affected acceptance; reducing supported workflows is not approved.

## Definition of done

- Current handoff: confirmed local criteria-baseline commit with acceptance checks and no shared epic mutation.
- Future authorized delivery: every confirmed criterion demonstrated from current source using the focused existing checks, with actual elapsed time and the live-host-unverified limitation reported. No further App/VS Code smoke, model probes or helper-permission retries are required by the confirmed verification revision.
