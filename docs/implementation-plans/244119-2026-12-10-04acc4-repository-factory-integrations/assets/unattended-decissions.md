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
