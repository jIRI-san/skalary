# Intent

<!-- Captured during the /cip interview. Placeholder — replace before drafting. -->

## Goal

Make `/review-pr` lead to an actual in-editor human review, not merely a local Git diff.

## Desired outcome

Deliver GitHub first. Retain Azure DevOps' exact local comparison and web handoff pending a separate qualification.

### Selected operator wording and confirmed interpretation

- Source/date: operator in the linked discussion and this `/cip` choice, 2026-12-11.
- Operator wording: "where i can use the vscode pr review functionality"; "GitHub first; qualify Azure DevOps separately".
- Confirmed interpretation: GitHub in-editor review first; Azure qualification does not gate GitHub.
- Scope/exception: The caller selects the exact PR from the isolated window; the helper does not promise automatic attachment. An unavailable or mismatched integration gets an explicit fallback.

## Success signals

- The operator sees the selected GitHub PR's changed files, opens an inline comment editor, and sees review controls on the expected head in an isolated window.

## Non-goals

- No Azure extension adoption or in-editor support claim in this plan. No setup automation, auth/trust changes, Git push, or review/PR writes by the skill. No redesign of Git comparison, `/cr`, provider resolution, or launch architecture.

### Delegated discretion and deferred choices

- Authorized choice and bounds: reuse the documented extension workflow and existing verifier; change checkout mechanics only if required and isolated.
- Deferred choice, owner, and resolve-or-stop condition: operator selects the Azure extension/profile and separately qualifies exact workspace attachment, comments, and review controls before advertising the Azure path.

## Definition of done

- GitHub handoff and fallback are distinguishable, deterministic checks protect isolation and Azure behavior, and the human desktop gate confirms the smallest supported live GitHub path.
