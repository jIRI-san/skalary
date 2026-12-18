---
description: Active direct review, Git criteria, evidence, standards, history and compaction.
globs:
  - scripts/skalary/{DirectWorkflow.psm1,Get-DirectPlanArtifactConsumerContext.ps1,Get-DesignNoteCompactionContext.ps1}
  - scripts/skalary/Get-PlanIndex.ps1
  - tests/skalary/DirectWorkflow*.Tests.ps1
---

# Direct workflow core

`DirectWorkflow.psm1` is shared by CR, DR, CI, and autopilot. The historical adapter serves CR, DR,
CEP, and CIP. Manifests install the canonical closure; `Sync-PluginScripts.ps1` owns generated copies.
The adapter imports only `PlanState.psm1`, `SecretGuard.psm1`, and `DirectWorkflow.psm1`, reads at most
three confined Markdown artifacts (plan or selected epic intent), screens secrets, and frames accepted content once. It has no retired
receipt, review-run, ledger, or harvest path.

For one selected single-file artifact, `-Section` matches a unique, case-insensitive Markdown ATX
heading and returns its subtree. `-DecisionId` with `-ArtifactKind Decisions` selects a heading or
list entry beginning with that ID (including a `Proposed` prefix and indented continuations).
Fenced code and block comments are not selector matches. Excerpt provenance includes the inclusive
1-based source line range. An absent or ambiguous selector returns a diagnostic, never the whole
artifact. Confinement, source-size and whole-file secret screening happen before extraction; the
aggregate byte limit applies to returned content. Without a selector, full-artifact reads are unchanged.

Plan inventory includes only folders containing `plan.md`; retained transcript-only directories from an
archive move are artifacts, not duplicate plan identities.

| Primitive | Contract |
|---|---|
| `Get-PlanIndex.ps1` | Keeps requirement/risk/decision discovery and adds case-insensitive filtered active/archived plan/epic intent candidates with provenance and at most three 240-character snippets per artifact. |
| `Test-PlanCriteriaBaseline` | Requires one protected-criteria blob set across historical confirmation-marker copies, rejects staged marker drift, and compares both index and worktree intent, requirements, risks, and decisions by Git-filtered blob identity. |
| `Write-DirectReviewReport` | Validates source/tasks/findings and atomically writes a confined report by default; opt-in `-ResultOnly` returns the same normalized live result without creating directories or files. |
| `Invoke-DirectEvidence` | Evaluates supplied current tests/files and the active exact-scope review without persisted authority. Test IDs may include colon-delimited namespaces (for example `test:eval:RCS.AlignmentContract`); the full ID after `test:` must match a live supplied result. |
| `Test-PlanRequirementDisposition` / `Get-DirectPlanCompletion` | Validate exact confirmed priority/branch/step and owner, then distinguish delivered, alternative and omitted outcomes from current typed evidence. An omission does not pass failed functional evidence or release a functional dependent. |
| `Resolve-DirectReviewStandards` | Parses optional bounded local Markdown against caller-supplied base rules. |
| `ConvertTo-UntrustedReviewBlock` | Redacts high-confidence secrets and applies collision-safe framing. |
| `Get-DesignNoteCompactionContext.ps1` | Requires the canonical repository root, then uses Git paths and the active index to trigger finalization and batch candidates at five maximum. |

Filtered `Get-PlanIndex.ps1` calls cache the archived plan projections (structured records plus
searchable intent lines), not final results for a particular filter. One replaceable cache per
physical worktree lives under `skalary/plan-index` in the user's local data directory (or
`XDG_CACHE_HOME`). The fingerprint covers the layout inputs and source bytes, including dirty
changes, plus the parser bundle. Linked archive inputs bypass reuse. Missing, stale, or unreadable
cache data falls back to Markdown; records with parse failures or secret matches are not persisted.
Active plans, epic intent, full inventory calls, and all criteria and evidence reads stay live.
Live intent search reuses the call's corpus confinement context. The plan layout selects the intent
path, its parent is validated even if the asset is missing, and the stable open validates the file.

Each criteria check reuses its freshly resolved plan confinement and batches baseline tree, index-stage, and
Git-filtered worktree blob reads. No result survives the call: marker history, confinement,
unmerged-index refusal, and every protected asset comparison remain current on each invocation.
Marker pickaxe history includes copy/deletion events, not only approval introductions. Inspect every
matching plan path in those trees, including trees with multiple copies; require all four protected
blobs to exist and agree by plan-relative asset path. Identical sets are one approval even when progress,
archive location or marker count differs. Conflicting or incomplete historical copies refuse even if
later deleted. Reverse topological traversal retains the first equivalent commit as `BaselineCommit`,
not as a shortcut around comparison; live duplicate plan identities still refuse during resolution.
When a refusal names a resolved plan, the diagnostic pairs its canonical ID and readable slug;
the successful result still returns the machine `PlanId` unchanged.

Reports at `assets/reviews/phase-<N>.md` or `final.md` are advisory. Native roles, budgets,
progress-based recovery, one-terminal-review sequencing, and visible non-clean stops remain readable
workflow instructions.

Benchmark canaries are not direct-review or origin authority. The CI source owner validates live
context-bound typed instruction responses and independent helper execution; retained comparison
coverage remains descriptive. Neither journal history nor a saved coverage file recreates those
live values. Host-created recipients are associated only after the marker request; original live
request data and observed recipient/workspace are revalidated in the consuming invocation.
Existing review counts, role limits and `Invoke-DirectEvidence` authority are unchanged.

DEC-15 permits an explicitly admitted observational pilot to use participant-reported
workspace/HEAD and actual projected-helper executions after a matching marker. It is separate
from strict canary evidence and cannot populate `ObservedOrigin` or strict retained source
coverage. The live evidence reports first-turn purity, exclusive loading, routing and isolation
as unknown. Missing/mismatched recipient/helper/workspace/continuation observations stop task
admission; the private comparator retains its incomplete-source diagnostic.

CI and autopilot share one installed compaction protocol: model judgment preserves semantics while the
helper owns deterministic trigger, active-index inventory, and batching. Native terminal feedback
owns bounded read-only analysis of the admitted plan and journal.
