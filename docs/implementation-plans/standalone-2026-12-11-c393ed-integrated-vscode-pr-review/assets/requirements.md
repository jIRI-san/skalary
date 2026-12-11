# Requirements

<!-- Every discovered edge case belongs in this table, assets/risks.md, or an explicit non-goal in assets/intent.md. -->

| ID | Requirement | Acceptance Criteria | Phases/Steps |
|----|-------------|---------------------|--------------|
| REQ-1 | In-editor GitHub handoff | For an open same-repository GitHub PR, give exact selection and documented extension steps in the prepared window; the operator verifies matching repo, PR and head, changed files, inline comment editor and visible review controls. Report window request separately from attachment. `test:ReviewPr.InEditorHandoff`; human record in 1.2. | 1.1, 1.2 |
| REQ-2 | Preserve exact comparison and isolation | Exact merge-base-to-head comparisons remain available. No caller checkout, refs or shared settings changed by the helper except any explicitly bounded review-owned refs in DEC-3. Missing editor/extension/auth, failed checkout, wrong head, or unsupported fork path does not count as Review Mode; explain the blocker where known and retain the diff and selected web link. `test:ReviewPr.ExactLocalComparison`, `test:ReviewPr.InEditorHandoff`; manual identity check in 1.2. | 1.1, 1.2 |
| REQ-3 | Preserve Azure DevOps fallback | Existing Azure metadata/ref verification and exact diff plus Azure PR web handoff stay available. No Azure integration setup, support claim, or dependency on Azure live access for GitHub delivery. `test:ReviewPr.ProviderHandoff`. | 1.1 |
