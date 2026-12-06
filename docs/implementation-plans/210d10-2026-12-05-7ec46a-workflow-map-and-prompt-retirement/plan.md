# 7ec46a: Workflow map and prompt retirement
<!-- plan-id: 7ec46a -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:d643f0b88a0b6e64746bb3c6a892ab2fcab5387e500a7adc9da434953dd91b3b -->
<!-- epic: 210d10 -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: dotnet:none; npm:none -->

## Assets

- Intent — [assets/intent.md](assets/intent.md)
- Domain model — [assets/domain.md](assets/domain.md)
- Approved design — [assets/design.md](assets/design.md)
- Requirements — [assets/requirements.md](assets/requirements.md)
- Risks — [assets/risks.md](assets/risks.md)
- Decisions — [assets/decisions.md](assets/decisions.md)
- References — [assets/references.md](assets/references.md)

## Phase 1: Native entry points without prompt files

- [x] 1.1 Preserve architecture-note update and ADR harvest in the native skill and retire its wrappers (REQ-1, RISK-1) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** The native architecture-notes skill routes a finalized-plan harvest to the existing helper without either prompt. Discrete decision records produce proposed ADRs; a summary-only plan produces a zero-ADR manifest.

  **Likely touchpoints:** Architecture skill and guides, index template and active index, helper synopsis, plugin manifest, architecture structural evals and marketplace.

  **Constraints:** Reuse `Import-ArchAdr.ps1` with explicit `-PlanDir` and `-RepoRoot`; preserve quarantine and separate human promotion. Do not add a CI hook or choose a finalized plan without caller intent.

  **Verify:** In a disposable consumer without `.github` mirrors, exercise the manifest-materialized helper with discrete decision records and with only a flat summary. Check for an unreviewed, proposed ADR in `.staging/adr` and `.staging/ADR-HARVEST.md` reporting one ADR for the first fixture and zero for the second. The active index stays unchanged; a repeated import leaves an existing ADR untouched. Use existing [focused structural checks](assets/references.md#focused-verification) for native routing instructions: normal update stays distinct, a named finalized plan routes to harvest with both arguments, and ambiguous or nonfinalized requests are refused before helper invocation. The confirmed verification revision requires no further live-host smoke and does not claim App/VS Code routing parity.

  **Stop/escalate when:** A finalization request cannot identify exactly one eligible plan, an installed helper is missing, or preservation appears to require changes to CI or automatic promotion. Report the affected behavior; do not change ownership.

  </details>

- [x] 1.2 Retire the remaining wrappers and verify the four native packages and catalog (REQ-2, REQ-3, RISK-2, RISK-3) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** No tracked prompt file or installed manifest prompt entry point remains; `/cr`, `/dr` and `/design-notes` still resolve to their native workflows.

  **Likely touchpoints:** Other three packages, four-manifest/catalog final check, directly affected docs/metadata, `PromptShortcuts.Tests.ps1`, `ReviewConsumerInstall.Tests.ps1` and design-notes structural evals.

  **Constraints:** Keep the CR/DR agents and runtime entry paths. Keep generic prompt support outside these shipped entry points. Change each affected package version once; regenerate the catalog, not a project mirror. Share publisher and test write paths serially with 1.1.

  **Verify:** Run the [focused existing checks](assets/references.md#focused-verification) over the candidate's manifests, materialized packages, retained native skills/agents and dispatch instructions. Report App/VS Code routing parity as unverified; the confirmed verification revision requires no further host exercises, model probes or helper-permission retries.

  **Disposition:** Operator-approved local integration of the preserved source after focused checks; the prior assignment remains refused. App/VS Code routing parity is unverified.

  **Stop/escalate when:** Focused package/native-entrypoint checks fail, source-identical fixture proof is unavailable, or a routing regression is demonstrated. Missing live-host smoke alone is not a blocker under the confirmed verification revision. Do not claim host parity, publish to obtain proof, or restore wrappers as a fallback.

  </details>

## Phase 2: Operator map

- [x] 2.1 Add the current workflow and ownership map to the operator guide (REQ-4, RISK-4) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** An operator can follow planning, execution, review and adjacent workflows to their next handoff and tell which workflow, host, or human owns each effect.

  **Likely touchpoints:** `docs/operator-guide/README.md`; existing links to owner guides and contracts.

  **Constraints:** Use the observed map in [design](assets/design.md#current-workflow-at-fbdca837) as the baseline. Keep the historical wrappers in the plan's separate migration record, not in the guide's supported routes. No new authority or promise about sibling work or host qualification.

  **Verify:** Render the map and follow its links. Trace an ordinary plan and review, an optional workshop or epic path, conditional compaction versus explicit ADR harvest, and bounded configuration apply versus provider writes. Check that ownership, human gates and host limits are labeled.

  </details>
