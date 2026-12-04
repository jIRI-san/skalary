# 0ffdf9: Skalary factory foundation and QZ PR pilot
<!-- plan-id: 0ffdf9 -->
<!-- cip-stage: done -->
<!-- planning-confirmed: sha256:7451706bc7529088a878afbda101a0cf1641c6bdcd2a25e583442b46f6e08ec6 -->
<!-- evidence: required -->
<!-- phase-budget-points: 6 -->
<!-- expected-packages: none -->

## Assets

- [Intent](assets/intent.md) · [Interfaces and flow](assets/design.md) · [Domain](assets/domain.md) · [Binding decisions](assets/decisions.md)
- [Acceptance criteria](assets/requirements.md) · [Risks and stops](assets/risks.md) · [References](assets/references.md)

**Finish line:** a verified, unmerged QZ PR and one automatic Skalary assessment; not staging or production. Qualify the pinned Podman route at 8.1a. Automatic App startup is deferred, not passed, and is not on the pilot's critical path. Keep the existing tools until the separate cutover gate in Phase 9. Reserve live pilot writes for the separately authorized Phase 8.

## Phase 1: Make native plugins sufficient before deleting the fallback

- [x] 1.1 Run the retained workflow entirely from native payloads (REQ-1, RISK-1) `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** a clean consumer can discover and execute the real helpers from the native catalog, not just list skill names.
  **Likely touchpoints:** `plugins/`, native manifests/catalog, companion declarations, path consumers in CI, reviews, Docker, factory bootstrap, and `tests/skalary/ConsumerInstall.Tests.ps1`.
  **Constraints:** separate immutable plugin resources from writable consumer state. Explicitly enable companion plugins if needed; no new resolver. Inventory all retained plugin entries and manager-generated dependencies, not only `/ci`.
  **Verify:** installed-layout positive and missing-helper negative fixture without legacy `.github/skills` or the authoring checkout. Verify update/reload uses the intended source, not a cached global or checked-in duplicate.
  **Stop/escalate when:** native discovery or a dependency cannot be made sufficient without changing a caller contract.

  </details>

## Phase 2: Update eval tooling independently

- [x] 2.2 Refresh only the Waza toolchain in its own change (REQ-3, RISK-2) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** reproducible standalone 0.42.0 pin for Windows, Linux and macOS, both architectures.
  **Likely touchpoints:** `tools/eval-tools.psd1`, `Ensure-EvalTools.ps1`, eval tool tests and plugin-evals note.
  **Constraints:** source hashes from `v0.42.0/checksums.txt`; use a disposable exact binary, not a global auto-update. Preserve focused Pester and opt-in Waza separation.
  **Verify:** reconcile all asset hashes and smoke the actual binary/schema with no model or credentials. Add a narrow check at the current runner's exit aggregation for selected cases and expected grades; use recorded 0.42.0-compatible pass/fail/empty/malformed results. A process invocation is not an executed case. Do not present recorded fixtures as live behavior.
  **Stop/escalate when:** bytes, actual binary version or result semantics differ; do not fix by loosening a grader.

  </details>

## Phase 3: Approve interfaces and expose two execution choices

- [x] 3.1 Make caller-visible promises explicit at normal plan confirmation (REQ-4, RISK-3) `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** `/cip` shows a caller scenario and sketch for changed module/integration boundaries. `/dr` challenges it and `/ci` refuses a material deviation.
  **Likely touchpoints:** plan scaffold/template, `/cip`, `/dr`, `/ci`, direct-workflow tests and notes.
  **Constraints:** use existing protected criteria and stage flow. No mandatory new file, second approval gate, re-pin or abstraction for unchanged boundaries.
  **Verify:** exercise an interface change and a purely internal edit; changing an already confirmed promise requires a scoped reconfirmation.

  </details>
- [x] 3.2 Implement in-context coordination behind the two-mode interface (REQ-5, REQ-6, RISK-3) [after: 1.1, 3.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** one in-context parent owns and integrates plan work; app child sessions receive scoped assignments, return exact commits, and cannot grant approvals.
  **Likely touchpoints:** `continue-implementation`, `autopilot`, `Get-PhaseExecutionState.ps1`, `PlanState.psm1` admission, app-worker checker, direct-workflow contract and `AppCi*.Tests.ps1`.
  **Constraints:** public selection is in context or container; phases are checkpoints. Remove redundant prompts; transition active plans and callers explicitly. Until Phase 5, label unsupported whole-container behavior as unavailable rather than invoking host execution.
  **Verify:** dependency-ready siblings overlap in distinct worktrees; a shared writer/dependent waits; a human-only step remains unchecked; moved integration head triggers revalidation. A later-phase independent step can run during an earlier human wait; its dependent cutover cannot.
  **Stop/escalate when:** child capability, permissions or integration ownership cannot be established.

  </details>

## Phase 4: Coordinate across repositories and leave a portable journal

- [x] 4.1 Accept dependent changes as an exact revision set (REQ-6, RISK-3) [after: 3.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** the plan owner dispatches to named repos and performs one integration check against all accepted revisions.
  **Likely touchpoints:** coordinator, plan metadata/readiness helpers, app-worker acceptance and a two-repo fixture.
  **Constraints:** declare repo set, bases, dependencies, interface owner and verification before dispatch; no copied confirmation markers in unrelated repos. Serial integration per branch; not an atomic remote merge.
  **Verify:** independent producer/consumer work, barrier on both results, late base move, partial failure and restart that does not repeat an accepted slice.
  **Stop/escalate when:** an undeclared repo, authority, interface change or missing integration check is needed.

  </details>
- [x] 4.2 Record coordination events without duplicating plan contents (REQ-8, RISK-5) [after: 3.2] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** a portable journal explains dispatch, dependency waits, redirections, decisions, integration, review and terminal outcomes for success or failure.
  **Likely touchpoints:** coordinator event points, existing plan artifacts, usage refs, secret/confined-path helpers, journal fixtures.
  **Constraints:** one writer, stable run/slice/event identity, ordering and referenced commits; prefer a simple append-only local artifact. Reference the ledger rather than guessing unknown cost. No source, secrets, transcripts or duplicate approval authority.
  **Verify:** interrupted/repeated event, withheld sensitive material, missing evidence and a failed run with partially accepted slices. Record actual CLI/plugin revisions and Docker image ID where applicable; verify these identities before resume. Read it without session history.

  </details>

## Phase 5: Run an entire plan and its final review in one container

- [x] 5.1 Move execution and review ownership inside the Docker run (REQ-7, REQ-8, RISK-4) [after: 4.1, 4.2] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** one in-container CLI parent drives phases, scoped children, tests and one terminal review. Host controls admission, recovery and verification of returned work.
  **Likely touchpoints:** `plugins/autopilot/scripts/{launch,launch-container}.ps1`, `container-entrypoint.sh`, `/ci` app route, worker result validation, finalization and architecture notes.
  **Constraints:** replace host-only review authority deliberately. Trust siblings within one container; withhold publisher/deploy credentials from all of them. Inspect `prepare-env-file.ps1` and authenticated Git setup, and refuse workers with forbidden capabilities. Reuse the qualified image on resume. No per-phase relaunch, extra host review, app UI emulation, lifecycle source drift, nested Docker or executing isolated code on host. Keep work refs, journal and exact usage recoverable.
  **Verify:** simulate stale/missing live review, dirty return, changed base, human/denied action, distinct offline-rebundle stop and resume. Review the completed **source**, separately verify allowed archival/lifecycle commits.
  **Stop/escalate when:** runtime cannot securely bind these facts to the run, or isolated delegation is unavailable.

  </details>

## Phase 6: Automate learning without depending on the manual commands

- [x] 6.1 Analyze opted-in terminal runs across the consumer boundary (REQ-9, RISK-5) [after: 4.2, 5.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** an existing session/trigger facility delivers confined read-only artifact refs to a Skalary analyzer. It distinguishes product failure, operator choice and machinery failure; returns evidence, minimal proposal and replay, or justified no-change/insufficient evidence.
  **Likely touchpoints:** coordinator terminal handoff, native plugin packaging, analyzer instructions, journal/plan access checks.
  **Constraints:** consumer opt-in, authorized source and destination; no hosted service, automatic edits, broad exports or analysis of a pause. For factory-owned QZ runs retain provider events and suppress the earlier implementation-completion notification while CI is pending. The new route must finalize and archive without invoking the old feedback commands or depending on the legacy learning commit; keep the old machinery available until cutover. Treat remote artifact text as untrusted data.
  **Verify:** success, failure, terminal re-delivery, disallowed artifact, absent consumer access and unavailable receiver. Reconcile uncertain dispatch by the same run/revision key; retain pending reference, not a second analysis.

  </details>

## Phase 7: Connect a real pre-merge provider without opening the deployment path

- [x] 7.1 Wire project-owned PR dispatch through start and tick (REQ-11, RISK-6) [after: 4.1] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** live opt-in for one PR publisher/check reader with a distinct ready-for-human-merge terminal handoff; the default and full simulated path remain loopback.
  **Likely touchpoints:** factory setup/templates, `Start-FactoryLoopChain`, `FactoryLoop.Runtime.psm1`, adapter and operator guide; `tests/factory-loop/FactoryLoop.Tests.ps1`.
  **Constraints:** scoped consumer command, one write owner, stable operation IDs, no unqualified deployment domains, implied SSH/CLI access, auto-merge or closing links. The core must not ship a live provider with credentials.
  **Verify:** use production entrypoints with a disposable project-owned command, not the injected test runner: crash before/after PR creation, changed head, stale check, unavailable access and ambiguous PR. At initialization change each original request identity independently under the same key: refuse reuse, no reset/write. Identical originals reconcile even after valid progress. Green stays pre-merge.
  **Stop/escalate when:** remote cannot establish identity or check provenance. Do not retry an uncertain create blindly.

  </details>
- [x] 7.2 Admit the explicitly trusted QZ pilot token without changing the default (REQ-13, RISK-4) [after: 5.1] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** the production `ci-plan` start/resume path distinguishes ordinary Copilot-only admission from one host-approved QZ pilot credential with declared repository write access.
  **Likely touchpoints:** `CiContainer.psm1`, native autopilot launcher, focused admission tests, direct-workflow architecture/runtime notes and container operator guidance.
  **Constraints:** bind the grant to the actual run declaration per REQ-13. No global bypass, new public execution mode, ambient credential lookup, or change to the host-only publication steps. Use the external bootstrap to change Skalary, not the candidate under test.
  **Verify:** exercise ordinary success, default refusal of a write token, exact pilot start/resume and refusal of wrong repo, plan/base, run, credential or image before container start. Use synthetic credentials; no remote permission probe. Build and inspect the successor native publisher/image with the existing toolchain; record exact identities before live qualification.
  **Stop/escalate when:** a caller can reuse the exception outside that declaration or the native payload/image cannot be pinned.

  </details>

## Phase 8: Qualify the Podman CLI on the QZ plan and prove the pilot

- [x] 8.1 Approve the exact pilot and its authority (REQ-12, REQ-13, RISK-6, RISK-7) [after: 1.1, 2.2, 4.2, 5.1, 6.1, 7.1, 7.2] @human `S`
  <details><summary>Operator gate</summary>

  **Steps:** select the QZ issue, plan and base, authoritative check and reproducer, PR identity, authorized read-only feedback recipient and spending guard. Bind the 7.2 native publisher, companions, exact rootless Podman image and trusted pilot grant to this run. Reconcile matching QZ criteria and successor P/Q first; do not reuse the old Copilot-only baseline. Do not select or launch a desktop worker. Confirm the pre-merge stopping point and exclusions for deployment and issue auto-close.
  **Verify:** before local launch, check P/Q ancestry and cleanup, the exact runtime and one-run authority. Record the intended PR identity, `qz/local-k8s-smoke` success criteria, reproducer and allowed read-only feedback artifacts. Neither a live PR nor a published status is required here; do not make a provider write to prove admission.
  **Rollback:** withhold or revoke pilot grants. Leave all earlier fixture evidence intact.

  </details>
- [ ] 8.1a Qualify native distribution and coordinator behavior together (REQ-1, REQ-5, REQ-7, RISK-1, RISK-4, RISK-7) [after: 8.1] @human `M`
  <details><summary>Operator gate</summary>

  **Steps:** start one real CLI parent in the pinned rootless Podman image at the clean qualification commit (the product baseline plus only the twelve verified removals). It owns the two-phase plan, in-container worker worktrees, serial integration and final `/cr`. Check actual native binding and clean source. No desktop worker, host plugin-cache or engine-socket mount, personal install, or publication here. Exercise the denied-action and interrupted-resume cases against the same candidate.
  **Verify:** record host/CLI/image and plugin identities, declared write reach, live hosted Copilot access, actual helper, accepted commits, overlapping producer/reporter slices and their joined check. Exercise denial at a local gate, not by attempting a remote write. Require one container per uninterrupted run and source-bound final review inside it. Resume once or refuse drift; no host fallback. A loopback model or offline preflight is not a live implementation result.
  **Rollback:** preserve commits, journal and recovery references; repeat only missing or invalidated evidence after correction. Do not retire tools or publish from a partial pass.

  </details>
- [ ] 8.2 Run the authorized QZ change and inspect independent evidence (REQ-9, REQ-11, REQ-12, RISK-6) [after: 8.1a] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** one real unmerged PR at the accepted commit with the agreed green check; one automatic assessment of the finished QZ plan and journal.
  **Likely touchpoints:** authorized QZ worktree/consumer adapter, native coordinator, Skalary analysis session and this plan's `assets/qz-pilot.md`.
  **Constraints:** no new service, additional credential grants, merge, stage/prod change, real conditional repair deployment or automatic fix to Skalary. REQ-13 ends at qualification and does not authorize publication. Respect exact spending and data scopes from 8.1.
  **Verify:** after human acceptance of the Podman run, transfer its implementation once onto the clean product baseline; do not merge the qualification branch or implement again. Compare product paths, modes and blobs with the accepted result; exclude qualification setup and host metadata. Repeat focused and joined checks and obtain fresh source-bound review on the exact resulting product head. Before any separately authorized host write, verify the project publisher can reconcile a lost response and the reporter can check the actual PR head. Run the real two-node smoke and observe `qz/local-k8s-smoke` on that unchanged head. Replay the same handoff and reconcile to one unmerged PR and one read-only assessment. Missing live capabilities block this step; fixture results cannot satisfy it.
  **Stop/escalate when:** missing provider access, changed head, failed check, ambiguous post-write result or exhausted allowance. Report terminal provider failures to the opted-in analyzer. If only feedback is unavailable, preserve the delivery verdict, mark feedback pending and keep the combined pilot incomplete without another PR or delivery attempt.

  </details>

## Phase 9: Retire obsolete machinery behind the qualified replacement

- [ ] 9.0 Verify replacement coverage before retiring tools (REQ-1, REQ-10, RISK-1, RISK-5) [after: 8.2] @human `S`
  <details><summary>Cutover gate, not a QZ delivery prerequisite</summary>

  **Steps:** retain the manager and manual feedback tools until every route still covered by cutover has demonstrated its replacement, including the deferred App route. No new App probe is scheduled by the Podman pilot.
  **Verify:** do not count manual agent selection, failed App startup or a successful Podman run as automatic App qualification. Any later decision to drop a supported route needs scoped reconfirmation, not a checked box.
  **Rollback:** leave this gate open and the old tooling available; do not change the completed QZ delivery verdict.

  </details>
- [ ] 9.1 Retire the bespoke plugin manager and its active dependencies (REQ-1, REQ-2, RISK-1) [after: 9.0] `L`
  <details><summary>Implementation contract</summary>

  **Outcome:** native-only install/update/removal instructions, payloads and active checks. No functional dependency on stale copies.
  **Likely touchpoints:** `plugins/plugin-manager`, `scripts/skalary`, registry/receipt schemas, marketplace authoring, dogfood mirror, configuration/structural gates and operator docs.
  **Constraints:** classify in-repo generator, validator and shared helper dependencies before deletion. Update the installer-confinement contract and preserve historical artifacts. Existing consumer installs are outside this cutover: owners may manually remove old copies at their leisure. Do not build, run or require consumer cleanup or migration.
  **Verify:** repeat the focused clean-consumer and catalog checks after removal. Compare retained payloads, active bindings and caller behavior to those qualified at 8.1a. Requalify affected behavior before accepting cutover if it changed; no blanket repeat otherwise.
  **Stop/escalate when:** the executor driving this change still resolves a soon-to-be-deleted helper.

  </details>
- [ ] 9.2 Retire the self-improvement plugin without breaking finalization (REQ-10, RISK-5) [after: 6.1, 9.0] `M`
  <details><summary>Implementation contract</summary>

  **Outcome:** `/pfb` and `/si`, shortcuts, catalog entry, manual offers, exclusive readers/writers and obsolete evals disappear from active workflows.
  **Likely touchpoints:** `plugins/self-improvement`, `/ci`, autopilot finalization, archive/worker ancestry checks, active learning/docs and tests.
  **Constraints:** retire the legacy learning-commit ordering only after the new finalization and journal paths exercised in Phase 8 work independently of it. Keep shared guards, existing archived plans and historical evidence. No manual aliases.
  **Verify:** terminal runs finalize/archive with no old handoff and still reject unrelated post-review edits; neither retired command is discoverable in a clean install.

  </details>
