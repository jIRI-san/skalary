# 65b7e9: Advisory version checks
<!-- plan-id: 65b7e9 -->
<!-- cip-stage: drafted -->
<!-- planning-confirmed: sha256:bc578066ce1956bde4e6540147b004bc6e7a8459b2d244da67a5215c092833ff -->
<!-- execution-mode: in-context -->
<!-- scope: plan -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- [Intent](assets/intent.md)
- [Domain](assets/domain.md)
- [Design and estimates](assets/design.md)
- [Requirements](assets/requirements.md)
- [Risks](assets/risks.md)
- [Decisions](assets/decisions.md)
- [References](assets/references.md)

## Phase 1: Advisory execution and awareness

- [x] 1.1 Make observation and journal resume advisory (REQ-1, REQ-2, REQ-4, RISK-1, RISK-2) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** first usable demonstration in a disposable local real-Git fixture: open a run,
  resume after version/fingerprint drift and read its unchanged journal. Unreadable version output
  is explicitly unavailable; actual functional/non-version checks still determine validity.

  **Likely touchpoints:** canonical CoordinationJournal.psm1, native NativePluginSource.psm1,
  existing CiCoordination/NativePluginAdmission fixtures and identity consumers.
  Include prepare-ci-container.ps1, launch-ci-container.ps1 and canonical CiContainer.psm1
  admission/recovery/acceptance, plus existing container fixtures (DEC-6).

  **Constraints:** DEC-1/DEC-3/DEC-5. No broad recovery, fake version, rewritten header or weakened
  writer/criteria/resource checks. Keep native source selection usable.

  **Verify:** add focused cases in existing Pester files named `test:VersionAdvisory.Collection`,
  `test:VersionAdvisory.Resume`, `test:VersionAdvisory.Boundaries`. They fail against current
  enforcement and cover each advisory field, malformed version output, repeated open/read/resume
  and retained actual failures. Run existing Run-UnitTests.ps1 -TestPath with selected existing
  files and -TestName '*VersionAdvisory*'. Target five minutes including setup; before ten minutes
  name shorter alternatives or leave proof incomplete. Reuse compatible current proof.
  Update and run the affected existing identity/refusal cases as well, using their exact existing
  selectors discovered during implementation; new-only filtering is insufficient. Container cases
  retain original declaration/session authority while warning on current image-selection drift.

  **Stop/escalate when:** observation failure cannot be separated locally from required-resource
  or journal-authority failure without changing confirmed promises.

  </details>
- [x] 1.2 Reuse once-per-run awareness across admission routes (REQ-2, REQ-3, REQ-4, RISK-3, RISK-4) [after: 1.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** interactive admission records acknowledgment; resumed/unattended workers warn
  without prompting again. Legacy runs obtain missing awareness once on resumed admission.

  **Likely touchpoints:** CI/autopilot/unattended admission guidance and owner records,
  existing CiCoordination/AppCi/Unatended fixtures as relevant.

  **Constraints:** DEC-2/DEC-3. No implicit acknowledgment, new approval system or worker prompt.
  Absence/details/dismissal leaves only awareness admission pending, not a version-match demand.

  **Verify:** `test:VersionAdvisory.Awareness`, plus reused current resume/boundary proof.
  Cover explicit acknowledgment, absent/details response, repeat resume, later drift, fresh run
  and unattended inheritance. Synthetic instruction fixtures are not real host UI evidence.
  Use focused Run-UnitTests.ps1 -TestName '*VersionAdvisory*' and the 1.1 elapsed budget.

  **Stop/escalate when:** existing owner cannot retain awareness, or a fix requires unadmitted
  effect/permission authority.

  </details>

## Phase 2: Native consistency and documentation

- [x] 2.1 Synchronize payloads and document warning-only tracking (REQ-5, RISK-5) [after: 1.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** native copies and operator/design/architecture guidance match implementation.

  **Likely touchpoints:** existing synchronization/marketplace generators, affected CI/autopilot/
  unattended bundles, plan-workflow/autopilot-execution/unattended/plugin-registry design notes,
  arch-direct-workflow and operator guide.

  **Constraints:** DEC-4. Publisher consistency remains enforced; no personal install edits or
  publication. Record the accepted compatibility tradeoff in the affected Dubious decisions.

  **Verify:** `test:VersionAdvisory.NativeParity` in existing native fixture files with focused
  Run-UnitTests.ps1 -TestName '*VersionAdvisory*'; scoped existing synchronization check;
  `review:cr` on final implementation and consumers. Reuse REQ-1 to REQ-4 proof unless changed.
  Same validation budget; do not widen to broad/premium validation.

  **Stop/escalate when:** a consumer needs enforced identity outside REQ-4, or a locked contract
  needs human-owned change.

  </details>
