# Execution decisions

## 2026-12-11 - Step 1.2 / REQ-7 / RISK-8: disposable Podman authorization

**Observed basis:** step 1.1 and offline Kubernetes step 2.1 are owner-accepted. The operator
selected "Inspect local Podman (Recommended)", then "Start existing machine for inspection".
Only the existing `podman-machine-default` was started. Explicit-target inspection found a
responsive rootful server, cached images and no containers. Client version: 6.2.0; server: 6.2.1.
Startup emitted `Process exited with status 2` despite exit zero; subsequent machine inspection
reported running and the explicit connection answered info/image/container queries.

**Decision:** after seeing the target, resources, image, cleanup and planned invocation below,
the operator selected "Approve this disposable demo (Recommended)". This completes human step
1.2 only. Step 1.3 must implement and prove the selected demonstration; no runtime proof is
credited by this approval. Owner: this plan's coordinator.

**Approved scope:** `04acc4-20261211`.

- Existing machine `podman-machine-default`; explicit rootful connection
  `podman-machine-default-root`, URI `ssh://root@127.0.0.1:55687/run/podman/podman.sock`.
  Revalidate the observed target before effects; no ambient connection or alternate host.
- Cached Node `22.16.0-bookworm` base image
  `sha256:638ba469d588b3cb0f612c751f2442c1d2a4a06cc31cef4ad06a5b8cb9dd193e`.
  No image pulls, package/runtime installation or machine creation/start.
- Three sequential cases: success, wrong result, missing observation coverage. Container names
  `skalary-04acc4-demo-success`, `skalary-04acc4-demo-wrong-result`,
  `skalary-04acc4-demo-missing-coverage`. At most one running; each limited to 1 CPU,
  128 MiB memory and 64 PIDs. Existing `podman` network only; no host ports or mounts.
- New temporary consumer root `%TEMP%\skalary-04acc4-podman-demo-20261211`, observed absent
  before authorization recording. Refuse an existing root or conflicting resource; do not overwrite.
- Build disposable sample images from real immutable merge snapshots. Approval includes explicit
  local fixture Git merges and continuation for these three cases only. Remote PR-provider events
  remain simulated; no real PR, Kubernetes, QZ, production, private-log or publication access.
- Cleanup only files/containers/new images created by this demo. Preserve existing images,
  unrelated state and the running machine. No prune. Report cleanup failure or uncertain ownership.
- Planned invocation:
  `tests\factory-loop\Invoke-RealPodmanDemo.ps1 -Scenario all -ApprovedScope 04acc4-20261211`.
  The helper did not exist at approval. Its implementation must enforce this fixed scope and use
  the unchanged test supervisor; a necessary scope change returns to the operator before effects.
- Target five minutes setup through cleanup; stop and report before exceeding ten minutes.

**Rationale and consequence:** obtain the plan's required actual-runtime evidence on the inspected
machine without touching existing applications. Authorization is bounded to the listed resources,
not a general deployment grant. Failed behavior or missing identity/coverage leaves step 1.3 and
REQ-7 incomplete. No whole-plan completion, provider qualification or gate weakening follows.

## 2026-12-11 - Step 1.3 / REQ-7: real demonstration stopped incomplete

**Attempt and observed basis:** the approved invocation built an actual image from the installed
public lifecycle's merge snapshot, then returned `test-container-dispatch-uncertain`. The
success-case assertion expected `test-container-read`. Supervisor exit: 1; reported supervisor
elapsed: 54.367 seconds; measured preflight/setup-through-cleanup: 75.23 seconds. Wrong-result
and missing-coverage cases did not run. The native create error was suppressed by existing
adapter/runtime handling and remains unresolved. No functional result or observation window exists.

**Evidence limits:** the failed run did not retain its source/merge/artifact/final-image mapping
before cleanup; those identities are unavailable, not reconstructed. Later failed-attempt metadata
and diagnostic changes have syntax proof only. The passing offline lifecycle is not real proof.
The worker reported removal of four demo-created image layers, preservation of all preexisting
images and the running machine. The coordinator independently confirmed no matching demo
containers and no approved temporary root remained.

**Disposition:** no accepted commit and no step 1.3 checkbox change. Recoverable-only work remains
unstaged in session `d9350d82-cad3-48e5-b444-1bd973ad14ac`, branch
`jiri-san-real-podman-demo-step-1-3`, at unchanged base
`2ae7238565304ea0c7562c47243c2f2011e8d086`: demo helper, opt-in tests, sample application/acceptance,
and two boundary notes. Preserve it; do not integrate as accepted or retry uncertain effects.

**Open action and consequence:** the coordinator owns disposition of a bounded corrective visit
after identifying the native failure. Required real proof remains missing; step 2.3 and whole-plan
completion remain blocked. Independent offline setup/docs step 2.2 can proceed from accepted
Podman/Kubernetes source, without incorporating the failed demo or claiming its completion.

## 2026-12-11 - Step 1.3: one corrective attempt approved

**New observed basis:** upstream Podman 6.2.0 `pkg/specgenutil/specgen.go` parses `max-size`
through `units.FromHumanSize`; its vendored `github.com/docker/go-units/size.go` rejects negative
sizes. The shipped `--log-opt=max-size=-1` is therefore invalid. This is a concrete compatibility
defect, but original-attempt causality remains unproven because native stderr was lost.

Sources:
- https://github.com/containers/podman/blob/v6.2.0/pkg/specgenutil/specgen.go
- https://github.com/containers/podman/blob/v6.2.0/vendor/github.com/docker/go-units/size.go
- https://github.com/containers/podman/blob/v6.2.1/libpod/container.go
- https://github.com/containers/podman/blob/v6.2.1/libpod/container_inspect.go

**Decision:** after seeing the diagnosis, retained coverage checks and unchanged effects, the
operator selected "Approve one corrective attempt (Recommended)". Run after accepted step 2.2.
This grants one bounded corrective visit, not unlimited retries or additional resources.

**Correction and limits:** remove the rejected flag while still requiring the inspected effective
log limit to be unlimited. A finite limit blocks; do not change machine configuration or weaken
identity/coverage checks. All target, image, invocation, resources, fixture-merge and cleanup limits
in scope `04acc4-20261211` above remain unchanged. Fresh five-minute target, stop and report before
ten minutes, measured through cleanup; unchanged test supervisor.

**Owner and consequence:** the coordinator admits a clean current-source corrective worker after
step 2.2. The old dirty demo work remains read-only recovery input, not accepted evidence. Only
fresh actual success/wrong-result/missing-coverage proof with source/image/window identities and
cleanup can complete step 1.3. Another unresolved failure leaves it and dependent step 2.3 open.

## 2026-12-11 - Step 1.3 / REQ-7: corrective visit exhausted

**Observed outcome:** the single approved corrective invocation removed the rejected flag and
reached actual Podman build/create/read, then `test-functional-acceptance`. The unchanged
60-second supervisor timed out (exit 13); the helper propagated failure (shell exit 1).
Measured setup-through-cleanup: 95.69 seconds. No completed functional result or observation
window exists. Wrong-result and missing-coverage scenarios did not run. This is an incomplete
attempt, not proof of acceptance or proof that acceptance itself is defective.

**Retained attempt identities:** source `c739b7103a4452d58e34346c3d05d25b0cfd1b62`;
merge `c9d104408c1604651de108831ad3a91209e2ba89`;
artifact `0a53ff2b645b3f1514132edb577163d057700670c9c7e86d4323241300f37887`;
image `sha256:f74cb4e1f721e17981d0df7ec33157215a5d61d37a1785107f724bebd7d95d82`;
container `42ef4eb2cdb8ab67a2bbf52631551c8888c18d31a7e135534efc39e865cb41f9`.
Observation is null. Local Git merges and actual Podman operations are distinct from simulated
PR/provider events. The coordinator read the worker's retained helper output; it is historical
attempt metadata, not current passing evidence.

**Cleanup:** helper output records removal of the exact container, four demo-created image
layers and owned temporary root, with preexisting images and running machine preserved.
The worker also reported empty named-container/scoped-image queries and matching preexisting
image inventory. The coordinator independently confirmed the temporary root is absent.
No live retry, machine configuration change, pull, installation or prune occurred.

**Evidence limits:** worker-reported offline PodmanContract/Observations passed five cases.
The current-source lifecycle rerun timed out after the final assertion placement; the earlier
passing lifecycle is not credited to that final source. RealPodmanDemo and current TestLifecycle
remain failed/incomplete. No evidence permits completing 1.3 or dependent 2.3.

**Disposition:** operator-action stop (42), no integration or checklist advance. Session
`800d8e75-fb96-4865-937b-ee6ea3d335bc`, branch `jiri-san-podman-demo-corrective-visit`,
remains recoverable-only at unchanged base/result
`2f42aafd23895686e4d6c46c336f60b79c0b5d2e`, with five tracked modifications and four
untracked recovered demo files. The coordinator verified that state. Preserve this worktree
and the original failed demo worktree; neither is accepted source.

**Open action:** resolve the runtime-duration/evidence problem before requesting another bounded
live admission. The approved corrective attempt is exhausted. No timeout increase, additional
live run, changed acceptance promise or whole-plan completion is authorized by this record.

## 2026-12-11 - Step 1.3: scoped 120-second attempt approved

**Operator decision:** following the timing options, the operator accepted the proposed narrow
allowance and noted that this host may need more than 60 seconds for the whole lifecycle.
After reviewing the scoped amendment, the operator selected
"Confirm 120 seconds and one attempt (Recommended)".
DEC-9, RISK-11 and the focused-validation amendment are confirmed in commit
`ddd6144a98417c6e53bd18f172dc71f5efbf753e`, marker
`sha256:c6767ce79e5fe1535a54d15ce8e2189dd7d7cd837a2bf02dd9d3f3c82a1e6946`.

**Allowed change:** retain the existing supervisor and ordinary focused-test default/ceiling of
60 seconds. Only the exact selected real Podman demo scenario may explicitly request up to
120 seconds. Reject other/mixed scopes and larger limits. Preserve child termination, failed
evidence, all functional/observation assertions and cleanup. The implementation and directly
related contract tests/docs are included in step 1.3's amended scope.

**One live attempt:** after current-source offline checks and fresh admission, run
`tests\factory-loop\Invoke-RealPodmanDemo.ps1 -Scenario all -ApprovedScope 04acc4-20261211`
once, with the helper explicitly selecting the new allowance for each of its three sequential
scenarios. Revalidate the exact original connection/machine, cached image and absent resource
names/root first. All original target/resource limits, fixture-merge permission, exclusions and
cleanup ownership remain unchanged. No further machine startup, installation, pull or provider
effect is authorized. Another failure does not authorize an automatic retry.

**Timing and consequence:** the five-minute setup-through-cleanup target and stop/report before
ten minutes remain; reserve time for cleanup. Record phase timings in the existing sanitized
handback to distinguish host/setup overhead from a slow or stuck operation. Host overhead is
a hypothesis, not a proven cause or promise that the new deadline will suffice.
Preserve both prior failed drafts and historical journals. Keep 1.3/REQ-7 and 2.3 open until all
required current-source proof succeeds; no timeout allowance applies to offline lifecycle tests.

## 2026-12-11 - Step 1.3 / REQ-7: real demonstration accepted

The one DEC-9 invocation completed all three scenarios in 211.62 seconds setup through cleanup.
Actual local Git merges, installed public setup/start/tick, builds, containers and completed-job
requests were exercised; remote PR-provider events were simulated. Target was the approved
disposable Podman client 6.2.0/server 6.2.1 scope, not QZ, live Kubernetes or production.

| Scenario | Supervised time | Observed outcome | Source / merge |
|---|---:|---|---|
| Success | 56.159 s | `test-accepted` | `f5badd303ee9ab23131bb5b8dfb98810f2b8b696` / `c545226e8ca4525c6a21e9fc230ae7ea0cbbea20` |
| Wrong result | 46.198 s | `test-failed` / `test-functional-result-mismatch` | `2702919588ff02a7e264e0d3a1254cc0f3137da1` / `633b3e8e2806d48a7487452654fc01afda9b9c2b` |
| Missing coverage | 52.563 s | `blocked` / `test-observation-coverage-inconclusive` | `8e5b59ea86a15acd303643451d45eebc3086ac71` / `dbadc8eace58210298f28372e5ead8217b55c4e9` |

| Scenario | Artifact digest | Actual image ID | Container ID |
|---|---|---|---|
| Success | `0a53ff2b645b3f1514132edb577163d057700670c9c7e86d4323241300f37887` | `sha256:6ae071a4e6561f2e52a4fb9c1be3a9967f8bbf4ec87a75d52d95c47355477777` | `d63688c6edcde2c68d40b179edbe1284cd0bab7f6991c678217b54c28de7bae9` |
| Wrong result | `34476f66de1d09bf06c05244e38a62749f1c8c93a3564449e3f2a9cda5e30ee7` | `sha256:c2e9fd9a6dc8e94de29fe09ce4ff90eeb3e04e8f772dab79d3e938af2a26e1d0` | `11d149f5cb7b3bd2ecc6f05e172adc305061e9cacbb2c86a9322404c8cfa08c0` |
| Missing coverage | `8fac6e2469b37a80049d4a55f50c2d0e35b4d901ea03b3d9491cc24f7d608689` | `sha256:ba5d80e9f6a838d8a06483f5700653d39596e1b9c65defa7831564f370cb6bb3` | `647ebcc85ebdd81e666fc48440bae4b519b4b408e22c0b3e3e63f67ba58210ae` |

Success covered `2026-12-11T20:05:17.3031453Z` to `2026-12-11T20:05:18.3031453Z`;
the observed history bracketed that interval with two events and zero failures in the bound instance.
Wrong result stopped before observation. Missing coverage requested a one-second window from
`2026-12-11T20:07:30.688166Z` but did not establish history. The helper removed all three exact
containers, twelve new labeled image layers and the owned root; preexisting images and the running
machine were preserved. Owner rechecks found no demo containers, labeled images or temporary root.

Owner accepted exact worker `d3addc5ea916a0d4bef9959f6720865964f07f0a` at integrated
`1cb3680173223048c2bbe7a137f0d2454b1fbc75`. Current focused checks passed at the exact worker source
(107.83 seconds total); the merged lifecycle passed (27.90 seconds). Combined proof reused the one
approved live result because the merge changed only coordinator metadata relative to the tested
worker. The bounded result and phase timings remain in the worker handback; no raw application
logs were committed. Each observed scenario finished below 60 seconds; earlier host overhead
and the longer limit are not established causes. Another live invocation is not authorized.
Step 2.3 can proceed with offline evidence; whole-plan review and archive are still pending.

## 2026-12-11 - Step 2.3 accepted; ordinary finalization pending

Owner accepted worker `73174cab6fe761a2af36b476f8d2896abd15f514` from
`673cd425464344af9e9e293e542642ea8df1fa72`. Changes are only focused factory recovery/evidence
tests and the 2.3 checkbox. Thirteen owner-run cases passed in 192.24 seconds under the unchanged
ordinary 60-second ceiling; the merged observation-hygiene case passed in 22.26 seconds.
The current proof covers no duplicate uncertain create/build/acceptance, identity/config/command
drift refusal, allowlisted observation persistence and preserved human/production gates.

Product and accepted live-demo inputs are unchanged. Reuse the one observed real demonstration
only where exact source compatibility holds; no new runtime effects are authorized.
All implementation checklist steps are complete at `e3efa89fdd1367857c7c07f8945a7208520fc28f`,
not whole-plan completion. Ordinary finalization now owns the conditional design-note compaction,
one whole-plan direct CR, final evidence and exact reviewed-source archive. Whole-plan review
must include the implementation delta from `36311e438a914156af399710db589ef0f43d6976`,
not only changes since the later timing-criteria amendment.
