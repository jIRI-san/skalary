# QZ pilot: authorization and evidence

## Original approval (2026-11-30; engine and pins superseded below)

- Target: [jIRI-san/qz#3](https://github.com/jIRI-san/qz/issues/3). Original QZ base: `main@78d90995bcd5b600607c167889df07ca3226dbe0`. Recheck before dispatch; do not silently substitute another base.
- Skalary publisher: `jIRI-san/skalary@73e48087ea02ef54733684bd2d5c824bd8097fd4`. Native companions: `autopilot`, `continue-implementation`, `create-implementation-plan`, `design-review`, `code-review`, `factory-loop`. No personal plugin changes or vendoring into QZ.
- Initial approval: **Approve the bounded pilot**, **5,000 Copilot credits total**, not per host. The operator subsequently clarified that the spending guard for this test is preventing a runaway, not proving an enforceable real-time meter in the App. Retain the figure as a planning limit where usage is observable; no new allowance was requested. Do not infer usage from missing data or loosen credential boundaries.
- Runaway guard: one coordinator, one disposable App setup/probe and one fresh CLI container for the same confirmed plan; no duplicate implementation outside those runs. Use bounded checks and inspect progress/available usage at handoffs. Do not automatically retry an unchanged failure, replace idle sessions, or issue repeated paid calls while waiting. Stop on repeated/no-progress work, unexpected fan-out, or observed spend approaching the planning limit.
- Compare the native App and a fresh CLI container using the same confirmed QZ issue plan and starting revision in separate worktrees. Neither comparison run publishes. Human acceptance of both hosts remains a separate gate.
- Local reproduction: two authenticated QZ nodes, one disposable Docker-backed kind cluster, pilot-owned services and storage. A temporary checksum-verified kind binary is allowed. Check each node separately for distinct IDs, mutual visibility, and agreement on the leader. Clean up only pilot-owned resources.
- After successful qualification and human acceptance: one publisher, `feature/qz-3-local-kind` to `main`, one unmerged QZ PR; a separate reporter for `qz/local-k8s-smoke` on the exact tested head. Verify provider access, identity, trigger exclusions, and reconciliation before a live write. No publisher/reporter credentials in the implementation container, image, or pods.
- Feedback owner: factory pre-merge lifecycle. Read-only destination: this existing Skalary session (`f65ba40d-621c-40ea-8244-2ad269f8a03b`). Only the confirmed plan and its sanitized run journal at exact revisions; no product source, credentials, or transcripts. One advisory assessment, no automatic edits.
- Exclusions: no merge, issue closure, registry push, shared cluster, staging, AKS, or production.

## Evidence status

The issue was open and there were no open QZ PRs at admission. The issue-linked planning worktree started at the approved QZ base. A read-only native payload was materialized from the exact Skalary publisher. Materialization is not proof that the App or container loaded it.

**App admission stopped before implementation.** On desktop App 1.5.0, the QZ session produced a two-phase draft (SHA-256 `7fb598b8ec55ac9ec595f263421a507fb0d3e3c0ac428c1c0a41ecf991c25071`): image/lifecycle, then authenticated smoke/reporting. The coordinator verified the draft digest and clean QZ worktree at the approved base. The draft is not a confirmed shared QZ plan.

The exposed session metadata did not establish the six active plugin origins or an enforceable share of the aggregate credit ceiling. The [App customization guide](https://docs.github.com/en/copilot/how-tos/github-copilot-app/customize-github-copilot-app#adding-plugins) describes installation and enablement, not the revision this session loaded. The [SDK session limit](https://docs.github.com/en/copilot/how-tos/copilot-sdk/features/session-limits) is a per-session soft cap checked after calls. At this stop there had been no paid implementation dispatch, kind cluster, PR, status, or assessment.

**Approved validation retry:** remove only colliding Skalary skill/agent definitions on the disposable QZ qualification branch, never from the product PR. Enable the pinned native plugins without altering personal installs. In a fresh App session, compare the actually resolved component paths/bytes with the candidate and execute a real helper from that origin. Repeat independently in the fresh CLI container, not the kind cluster. A materialized plugin directory, a menu entry or a standalone CLI result is not App proof. The absent App credit meter is no longer an admission blocker by itself.

**Qualification setup:** QZ `jiri-san-qz-native-app-qualification@a7b75c125fd5a78129207e3912abe7d74663646b` is a clean direct child of the original base. The only changes remove seven same-name skill entrypoints, three agent entrypoints and two prompt shortcuts. Nothing was copied into QZ, pushed or installed personally. All 182 files in the six external candidate packages matched their publisher Git blobs. A fresh App worktree must inherit this qualification branch, not `main`. Removing duplicates does not activate a marketplace. The App launcher available here has no per-session plugin-directory option. GitHub documents repository-scoped [plugin defaults](https://docs.github.com/en/copilot/reference/copilot-cli-reference/cli-config-dir-reference#repository-settings-githubcopilotsettingsjson); this App has not demonstrated a scoped binding to this external candidate, so no unbound session was dispatched.

**Container preparation only:** built the native runner from the six-package source on the local Docker engine with `COPILOT_CLI_VERSION=1.0.117`. Image `sha256:7c5101fbdcd3e1576ef11e32cb95ab94503465f48476702ca6c6a3bb7cad9009` is `linux/amd64`, user `autopilot`. No QZ code, credentials or registry push was needed. This is not a two-host qualification result.

**2026-12-01: container origin and helper verified.** With that exact image, an empty CLI home, no network, no credentials and no host plugin-cache mount, CLI 1.0.117 reported `autopilot`, `ci`, `cip`, `cep`, `cr`, `dr` and `factory-loop` as enabled plugin skills. Each resolved under its expected `/opt/skalary/plugins/<companion>/skills/` directory, and all seven `SKILL.md` hashes matched the publisher. From the CLI-resolved `ci` directory, `scripts/Test-Plan.ps1` matched SHA-256 `735fdc247cf7dbdd792ba500059d9c3ce4a467246053ecec24bee462a2aecb3c` and passed `-Stage Draft` on a disposable export of Skalary plan `0ffdf9`. This tests native discovery and helper execution only, not the live QZ plan, delegation, terminal review or recovery.

The qualification worktree had neither shared nor local plugin settings when rechecked. A separate disposable CLI-home experiment with only local defaults and a read-only candidate directory returned no candidate skills without established repository trust; that is not a finding about the App. A worktree-local preference and a probe in the App that reads it remain separate from the successful explicit-directory container check.

The existing QZ qualification worktree at `a7b75c12` has one untracked file: `.github/copilot/settings.local.json` (493 bytes, SHA-256 `15bca77cc54c2aeec6b9d0fb31da43e0ea0ac28fd603d9f6b6f3c8a605b003df`). It selects the pinned local catalog and enables only the six named companions. It does not travel to another worktree. Keep it for qualification and remove it only if its size and digest still match.

**2026-12-01: App origin and helper verified.** In the retained qualification session, App 1.5.0's native skill loader returned seven paths under the six approved packages, and all 182 package files matched the publisher. The validator adjacent to the resolved `/ci` skill matched the same SHA-256 as in the container. It accepted a valid disposable draft (exit 0) and rejected a draft referring to nonexistent `REQ-2` (exit 1). The coordinator checked the seven skill hashes, the helper, and both fixtures against that session's `native-validator-probe/result.json` (SHA-256 `d78e7c35b400919e4a4d9a0aa8e05fa414c2450fec1f6a8727d18f443261272f`). No QZ implementation, delegation, trust decision, or usage figure is inferred from this result.

**2026-12-02: QZ plan boundary decision.** The operator selected **Revise the QZ plan boundary** for `d1ead9`. The unconfirmed draft (`71dacad7...`) serialized all steps and required an open PR before container final review. The revised shared plan must allow disjoint smoke and reporter work against one agreed evidence format, then verify them together. Both hosts finish implementation and local checks without publishing. The live kind smoke, failed-run cleanup, exact-head status, and one unmerged PR remain mandatory for the issue in 8.2, on one accepted QZ head after human acceptance of 8.1a. Retain the selected successful-attempt status semantics, per-pod auth/timing evidence, and explicit Docker provider. This decision is not confirmation of the revised criteria.

**2026-12-02: final QZ plan confirmation.** The operator selected **Confirm this plan** for `d1ead9` on QZ base `78d90995bcd5b600607c167889df07ca3226dbe0`, after the boundary revision. Confirmed eight-file draft SHA-256: `f30c162d5cb1206b619b3ddb6bea876aa1120313b384d7d677e752c9ec2995a9`; protected criteria digest: `ede22d0114cfadb9c0ad40ad7e819d576d3b80b96ec9f22902e521f8c4bb294c`. This covers intent, requirements, risks and caller-visible decisions. Steps 2.1 and 2.2 fork after 1.3, and 2.3 verifies them together. Record the script-owned confirmation in one local QZ plan-only commit; do not treat the pre-confirmation draft digest as that commit or as evidence of implementation.

**Shared baseline:** QZ commit `4fca212d5d9accdd270d01be484ee9e809dbf620` has sole parent `78d90995bcd5b600607c167889df07ca3226dbe0`, adds only the eight `d1ead9` files, and leaves the issue worktree clean. The pinned external baseline checker returned `ready` at that commit with the confirmed marker; step 1.1 has no unmet dependencies.

**Implementation admission stopped before step 1.1.** The shared commit restores the tracked project entrypoints excluded from the earlier successful App probe (`a7b75c12`). Repository-local plugin enablement does not override same-name project skills/agents, and its untracked settings file does not automatically follow a new worker checkout. No clean, supported candidate binding was established on the shared HEAD. The pinned Docker launcher clones and checks out each entire admitted base, not the App probe's filesystem view. The container precedence probe on this base could not run: the local Docker Desktop Linux endpoint was unavailable, including after one bounded start attempt. No Copilot-only grant was presented/qualified; the general host GitHub credential was not used. No implementation worker, run journal, source commit, or remote effect resulted.

Pending: reconcile the common execution baseline with the origin and product-scope constraints; restore the local engine and qualify a Copilot-only grant; run both hosts and obtain human acceptance; then verify the real PR, head-bound status, keyed assessment and replay. The successful origin probes remain valid for their original environments, not proof on a different checkout.

**2026-12-02: Podman prerequisite supersedes the earlier Docker run instructions.** Historical Docker results above are not Podman evidence. Skalary migration `c7f486aa3a31189cb62edbc9fa1c992b7eaae748` built native image `sha256:b25bde09fe62d9507688534a668b241c9fceef9a0bb6251643593b467814278d` on the existing local rootless Podman connection (client 6.2.0, server 6.2.1). All 21 offline toolchain cases passed. The shipped entrypoint invoked the real Copilot CLI 1.0.117 agent `autopilot:autopilot`, completed one loopback model-fixture turn, emitted transcript/usage, and stopped with `42` because the fixture did not complete the phase. No hosted inference, genuine credential, external Git write or QZ cluster was used.

QZ testing prerequisite `49fe4ca2fd3cedcf54924231b24e4daa0c8d038e` is a separate local commit on `78d90995`. The Windows Podman API pipe used the rootful store, not Skalary's rootless store. QZ passed 23 runtime guard cases and one real single-node leadership test with its containerized dependencies and cleanup. This does not qualify Compose, kind, the two-replica smoke, or a credentialed whole-plan run. Reconcile this product prerequisite into the common product baseline, not the qualification-only cleanup. Reconfirm the Podman provider, runtime pins and permission boundaries before resuming the live pilot.

The operator selected **Include the QZ test migration in the pilot PR**. Keep it as a distinct product prerequisite, keep the twelve qualification deletions off the product branch, and leave the one-PR/no-merge boundary intact. Earlier Docker pins and proof do not establish native App loading, container grant scope or kind compatibility for the new engine and publisher.

**2026-12-02: combined Podman confirmation.** The operator selected **Confirm both Podman revisions**. Skalary `0ffdf9` criteria: `5e579a095a17dbb30885b81b32eff201bbc5bdfaf176e707222b46cb2a1ea5f9`. QZ `d1ead9` criteria: `ff99f59e9c7e448b846966de6b258c76d79c1e11b412f4a8260c37da123080a2`; eight-file draft: `4c4d4ea7a2b0f12b560e9730a082710fa4105589922c5ad34c1e470131af60e7` on `587a0739c3d1699809c59ae9495a2fffa40e342c`. Its 14-path prerequisite delta matches `49fe4ca2`. Both qualification hosts use Skalary publisher `c7f486aa3a31189cb62edbc9fa1c992b7eaae748`, never the old Docker pin. Live kind must use the explicitly verified local rootless Podman connection/store; no Docker or rootful fallback. This authorizes materializing the plan-only QZ confirmation and its local twelve-deletion qualification child. It does not qualify either host, supply a container credential or release the publication gate.

**Confirmed Podman starts:** product `P = e6fc25398034999d90603291947338e41e68cad3` on `jiri-san-local-kubernetes-pilot`; qualification `Q = 4a28dc311831b66b0542bd0d6b7472c752a6ea99` on local `jiri-san-qz-podman-qualification`. The coordinator verified P is a clean eight-file plan-only child of `587a0739`, Q is P's sole-parent child, their plan trees are identical, and the complete P-to-Q delta matches the approved twelve-deletion manifest (`66d75881...`). Both execution hosts start at Q; neither publishes it.

**Podman admission at Q, offline portion:** the pinned rootless runner cloned a read-only Git bundle advertising only the Q branch, checked out Q with a clean index/worktree, resolved all seven skills from the six explicit native plugin directories, and invoked the discovered CI baseline helper. It returned `ready` for `d1ead9`, baseline P and the confirmed Podman marker. The probe ran without network, model calls, shared engine socket or credentials. The temporary bundle and probe container were removed. The App execution session was created from Q; its own native admission and both hosts' substantial implementation evidence remain outstanding. No live container launch was attempted with the general host GitHub credential.

**App admission at Q, after reopen:** the App loader resolved `ci`, `autopilot`, `cip`, `dr`, `cr` and `factory-loop` from the six `c7f486aa` package roots. The session verified 182 package files and the catalog; its loader-adjacent `Test-Plan.ps1 -Stage Draft` passed on `d1ead9`, and `Test-PlanCriteriaBaseline` returned P with the confirmed marker. `Assert-CiCheckout` then correctly refused: `Coordination requires a clean repository/worktree root.` The only dirty path was the agent-created, untracked `.github/copilot/settings.local.json` (493 bytes, SHA-256 `39a233c0fcaeaeb6e9438f7af7997b5ca3b7039680ebf0ea8739d5675f3d80b6`). No implementation step or worker was admitted. A reversible check must establish current native binding and a clean checkout at the same time; the earlier load is not proof after changing the startup file.

**Reversible startup cleanup:** in the same App process the coordinator moved its verified preference to session storage. At unchanged Q, normal Git status was empty, a first native `cep` invocation resolved to the pinned package, the adjacent plan checks passed, and the unmodified `New-CiRevisionSet` admitted the initial step's declared scope and checks. This establishes clean coordinator preparation without ignoring a file. It does not show which custom agent a fresh full App worker actually selects: `autopilot` skill discovery is not worker-agent selection, and a new worktree does not inherit the local preference. The coordinator restored the exact preference bytes without changing tracked files; the reversible backup was retained. No worker, journal or implementation result exists. Do not repeat this coordinator probe as a substitute for worker evidence.

**Fresh App worker diagnostic, not implementation:** one worktree was prepared at Q without a kickoff. The probe reported `agent=null` and `agent_scope=null` in the session record and no agent in its bootstrap record. It observed Sol/high and interactive mode, but no selected plugin-owned `autopilot` profile. The 182 package files and catalog matched the pin. The catalog advertises 15 entries; all six enabled companions were present, and the other nine directories were absent. This explains the shape of the discovery warning, not why no agent was selected. Temporarily moving the local preference proved a clean Q, but the worker could not independently establish fresh native binding in that state. It restored the original bytes. Step 1.1 remains unchecked; no implementation or publication occurred. No further probe is scheduled. This result is specific to the prepared idle-session path, not a finding about every App kickoff.

**Operator retry, same worker:** manual selection succeeded. The App reported `autopilot:autopilot` selected from the live marketplace (native selection event `534de78d-e183-4cc8-9e1d-3f8c006b192c` at `2026-12-02T17:19:23.783Z`, one active matching owner). The probe matched the applied agent profile to `c7f486aa` (11,614 bytes, SHA-256 `2a5247f86252387ee1533078c1a91c4a59a15c74568479a18cfe7b61b1e56ca9`) and freshly resolved all seven skills while the checkout was clean at Q. It then restored the unchanged worktree-local preference. Observed: `gpt-6.1-sol`, high effort, interactive; `context_tier=null`, not an explicitly recorded `default`. This supersedes the earlier current-session selection result, not the cold-start result. Autonomous first-prompt worker selection and explicit context remain unproved; no implementation step, review, or live gate was credited.

**Automatic App kickoff, one attempt:** On App 1.5.0 at `2026-12-02T17:37:13Z`, the coordinator requested a fresh worktree worker with `agent=autopilot:autopilot`, `model=gpt-6.1-sol`, `reasoning_effort=high`, `context_tier=default`, and `mode=interactive`. `create_session` created workspace `30b1aca9-c9c2-453d-abda-2014f94ba6a3` but reported `failed to start its Copilot session. The local workspace was kept.` The retained worktree was clean at Q with no local override. No worker turn ran, so no effective agent, model, context or helper invocation was observed. The session result supplied no underlying error or trust decision; the absence of an override does not establish a cause. No retry or manual wakeup was attempted. The next diagnostic is the App launch error for that workspace and timestamp, not another origin probe. This does not invalidate the earlier manual selection or Podman evidence.

**Operator-requested retry:** At `2026-12-02T18:10:37.523Z`, the same kickoff settings produced the same failure before the first worker turn. Workspace `9dc5cf6a-fd1e-4272-8df0-7e2d90fad599` was retained and verified clean at Q. The App returned no underlying startup error. Neither attempt established which agent or settings a fresh worker applied. No further attempt, manual wakeup, or implementation followed.

**2026-12-02: Copilot CLI upgrade for the Podman pilot.** npm's public `latest` tag resolved to `@github/copilot@1.0.119`. The new rootless runner is `localhost/skalary-autopilot:podman-c7f486aa-cli-1.0.119`, immutable ID `sha256:6b78faff36cb6613a3cd9af2080fafca01bfd183881d807f1312ba6faad059cd`. It was built with `COPILOT_CLI_VERSION=1.0.119` from the unchanged, admitted six-companion snapshot at `c7f486aa3a31189cb62edbc9fa1c992b7eaae748`; `15184fc5` updates the default for future builds. The native runtime identity helper reported CLI SHA-256 `0829e4954f9a39901fb976436356c314137c06052fd1e050f83a3f988768aef3` and native payload SHA-256 `b3f7b151677c709f5432098b00f84b7db6efd00710fce1dcb650526e33a9e775`.

On this exact image, all 21 toolchain checks passed. The production entrypoint ran the real `autopilot:autopilot` agent against an offline model fixture, emitted transcript/usage, and returned the expected `42` for an unfinished phase. In a separate network-disabled checkout at Q, CLI 1.0.119 resolved all seven native skills and the CI helper returned the confirmed baseline P. Use the new ID for a **fresh** run and bind live capability evidence to its identity; do not resume a 1.0.117 session against it or carry over a credential qualification. The old `b25bde09...` image remains available for rollback. These observations are not hosted inference, a QZ implementation, or live kind/PR evidence.

**2026-12-02: full toolchain refresh.** New rootless image `localhost/skalary-autopilot:tools-2c8f85e35f46`, ID `sha256:2c1e73d04b32e8fa33c9ac60dda24075422f2e8d0171c5cc5126e0bce3db2457`, was built without cache from publisher `2c8f85e35f46fa434e685171d4ad90c3a46d3dde` (autopilot plugin `1.3.59`). Observed as the non-root agent: gh `2.106.0`, Pester `6.2.0`, Node LTS `26.14.0`, npm `12.2.3`, Podman remote CLI `6.2.1`, PowerShell `7.7.0`, .NET 10 SDK `10.0.404`/runtime `10.0.15` and Copilot CLI `1.0.119`. All 28 tools installed through APT matched fresh Debian 13/Microsoft repository candidates; no host tooling was replaced.

The 21 image smoke cases, Pester 6 unit evidence and three structural eval cases passed on the new image. The production entrypoint completed an offline native-agent turn and stopped with `42` on unfinished work. At clean Q all seven native skill origins and the real baseline helper passed; it returned P. Runtime identity reported native payload SHA-256 `73dce4f447310c6975dde838ee25c522c65187cbc353285a7b111fba22f6176d` and CLI SHA-256 `0829e4954f9a39901fb976436356c314137c06052fd1e050f83a3f988768aef3`. Use the new publisher and image together for fresh admission. The preceding `6b78faff...` image is retained for rollback, not in-place resume. No hosted credential, live QZ run or remote publication was involved.

**Pilot resumed after the toolchain upgrade (planning only).** The operator selected Podman as the execution host. The pending Skalary revision makes 8.1a a real container implementation and human acceptance gate and moves deferred App proof to the separate cutover gate; it does not mark App startup successful. QZ `d1ead9` at product baseline `e6fc2539` still explicitly requires both hosts. Reconfirm matching criteria before creating successor product/qualification commits or dispatching. The rootless image above is present. No dedicated Copilot-only credential was supplied to this session or qualified for that image. Do not use the host GitHub token or send secrets through chat. No live run or provider write has started.

**Credential decision (planning only; supersedes the Copilot-only requirement for this pilot).** Read-only checks established private-QZ read access. The operator reported code, pull-request and workflow write access across all owned repositories and selected **Trust the QZ pilot container with the token**. No push, status, deployment or other write was tried; hosted inference and direct status/deployment grants were not established. Trusted processes could use those writes, including against another repository, but are not authorized to do so. The host publisher and exact-head reporter remain separate gated actions after human acceptance. No token was injected. The existing publisher/image rejects the grant. Step 7.2 proposes a scoped launcher change and successor pin; QZ REQ-9 and the two criteria baselines must agree before the live run. This decision changes neither marker and authorizes no dispatch or publication.

## 2026-12-03: step 7.2 successor, local development evidence only

Implemented source/native publisher: `jIRI-san/skalary@5811c8bbc65f9bca7e3602540b63350f42ccfd5c`.
Its parent is the assigned clean integration baseline `4a4b5966167cd8bd56b8546741a6ede1cee6baa7`.
The external `b36464be` bootstrap baseline helper repeatedly returned `ready` for `0ffdf9`,
criteria commit `4a4b5966`, marker
`sha256:e6ae1923b9cdbf5ebe7ca2c9ff698d7e8f7f118d2c2b9a5a921464892bda1f0d`.
Protected intent, requirements, risks and decisions were not changed.

The host may explicitly pass `ContainerPilotGrant` for QZ issue 3 / `d1ead9`, containing the
complete original declaration snapshot and credential hash. Start/resume binds the exact target,
qualification base, criteria, run, scope, native/runtime/image and credential. Without that argument
ordinary write-token refusal remains. Pilot reach declares code, PR and workflow writes across all
operator-owned repositories, `Publisher = true`, `GitCredentials = true` and
`Deploy = 'unqualified'`; neither direct status/deployment rights nor harmless downstream workflows
are inferred. The existing ACL-restricted env-file still passes only `COPILOT_GITHUB_TOKEN`.
No proxy, broker, token provisioning, ambient credential lookup or global-default change was added.
The host remains the only authorized publisher/reporter; parent/workers/tests receive local-work
authority, not remote-write authority.

Successor pins:

- Native companions, in order: `autopilot`, `continue-implementation`, `create-implementation-plan`,
  `design-review`, `code-review`, `factory-loop`. Autopilot `1.3.62`, CI `1.0.170`, factory `0.1.23`.
- Rootless Podman connection: `podman-machine-default`; observed client `6.2.0`, server `6.2.1`.
- Local tag: `localhost/skalary-autopilot:qz-token-5811c8bbc65f`.
- Exact image: `sha256:1b63e1b0d611c4bd90954779be26e7fbfd1be7f4705ce4c9b3be045a44dd4303`,
  `linux/amd64`, non-root user `autopilot`.
- Observed CLI `1.0.119`, executable SHA-256
  `0829e4954f9a39901fb976436356c314137c06052fd1e050f83a3f988768aef3`.
- Observed native payload SHA-256
  `023bf422da04d322015778e720d2ee527483da6575c43efa6fe7fe7265563876`.
  All 182 baked native files matched the immutable publisher archive. The image's
  `/opt/skalary/native-source.json` retains its original materialization root for the exact
  `ImageNativeSourceRoot` binding; read it rather than substituting a later snapshot path.

Focused evidence passed: five `test:CiContainer.QzPilotAdmission` production-launcher cases
(synthetic token, disposable Git repositories and fake Podman transport), ordinary Copilot-only
start/resume, default forbidden-capability refusal, the container manifest contract, changed-file
syntax, registry validation, and no-drift bundle/marketplace/dogfood checks. Refusals cover wrong
repository, plan, qualification base, criteria commit/marker, run, credential, image, native revision,
scope, issue, missing grant binding, false reach, unsupported deployment reach and changed/missing
retained labels, before create/start. Exact resume keeps the synthetic human gate unchecked.
The existing env-file carried only the synthetic token and was removed on return.
Overlarge/parallel test selections hit the existing 60-second deadline; narrowed serial selections
passed without raising it. Some transport cases still report the existing 30-second slow warning.
Required typed evidence and the nonterminal exact-source direct review passed at `5811c8bb`.

The successor image passed all 21 network-disabled toolchain smoke cases and the real native
`autopilot:autopilot` CLI turn against the loopback model fixture (`PODMAN_AGENT_OK`).
Runtime identity verified read-only native resources and a credential-free image/home.
These are not hosted-inference, real QZ implementation, engine-dependent product-test, live
credential-scope or final-review qualification results.

No Credential Manager access, real token, QZ checkout/execution, remote write or human approval was
used. Phase 8 remains unchecked. Before any live launch the coordinator must reconcile matching QZ
criteria and successor P/Q, explicitly approve this publisher/image and create a fresh exact-run
grant at 8.1. The predecessor publisher/image and grant are baselines, not reusable admission.

## 2026-12-03: corrected single-owner successor

Independent acceptance found that the first 7.2 successor allowed a second fresh start with
the same declaration/grant while its first container remained retained. The `5811c8bb` /
`1b63e1b0...` pins above are historical development evidence, not the accepted launcher.

Corrected native publisher: `jIRI-san/skalary@9376ea488b1c021d4f8e91836a381324c37a25c7`.
Only pilot creation now reserves `skalary-ci-qz-<run-id>` through Podman's atomic name ownership
on the admitted connection, without `--replace`, removal or check-then-create ownership logic.
A duplicate fresh start returns `42`, preserving the original attempt, input, labels and work.
Resume must name that original owner and pass the existing explicit decision/recovery checks.
Ordinary random naming is unchanged. `RepositoryWrite` now requires exactly three ordered string
elements; `@('code,pull-requests,workflows')` is refused. The existing direct-workflow architecture
note now distinguishes ordinary credentials from the technically write-capable, behaviorally
local-only pilot; its maturity remains `provisional`.

Replacement pins, superseding the earlier 7.2 pins:

- Native revision: `9376ea488b1c021d4f8e91836a381324c37a25c7`, with the same six companions/order.
  Autopilot `1.3.63`, CI `1.0.171`, factory `0.1.24`.
- Exact image: `sha256:5cbae8dd0ab958a69e19e7e0c9eaaa2ff6b9c2e80f1fa11df4bee51de42a60ab`.
- Local tag: `localhost/skalary-autopilot:qz-token-9376ea488b1c`, built from that committed archive
  on rootless `podman-machine-default`, `linux/amd64`, user `autopilot`.
- Native payload SHA-256: `0e79bcdaa39e5f3249319fb90c8796c888a7fed6296b4aafd2cb2a5ab54ab9c5`.
  All 182 baked native files again matched the exact immutable archive.
- CLI remains `1.0.119`, executable SHA-256
  `0829e4954f9a39901fb976436356c314137c06052fd1e050f83a3f988768aef3`.
  Use the replacement image's own `native-source.json` materialization-root binding.

All six current pilot production-launcher fixture cases passed, including duplicate fresh start,
unchanged retained input/source, alternate-owner denial, refusal without an explicit decision,
successful verified resume, missing/changed bindings and the joined-array negative. Ordinary
Copilot-only start/resume and forbidden-capability checks passed. Syntax, registry, distribution
no-drift and container contract checks passed; typed evidence and the corrected exact-source
nonterminal direct review passed. Focused transport runs retained the existing slow warnings,
without changing timeouts.

On the replacement image all 21 network-disabled toolchain cases and the native agent loopback
turn passed. Read-only payload and credential-free image/home checks passed. Separately, two
concurrent real Podman **create-only** requests for the same disposable name returned `0` and
`125`: exactly one unchanged owner existed, it never ran, and it was removed after inspection.
That probe supplied no credentials, mounts, worker execution or QZ payload.

Protected criteria remain unchanged and Phase 8 remains unchecked. No real token/QZ, remote write,
human approval or finalization was used. Reconcile QZ criteria/P/Q and explicitly approve this
replacement publisher/image and a fresh exact-run grant before any live dispatch.

## 2026-12-04: local run admission, not delivery acceptance

- Operator confirmed the timing change at `5e08b300` and one rootless `ci-plan` run:
  `qz-d1ead9-20261204-01` for `jIRI-san/qz` issue 3. Product `af722050df40fe867a8fcfcc4a49b5a49edec18c`;
  qualification `e9fdea3fe5a5920e863303f1699c81f0487ab673` on `jiri-san-qz-trusted-qualification`.
  The qualification commit is a clean direct child with exactly the twelve approved deletions; never push it.
- The network-disabled identity probe matched the corrected publisher, all six companions, CLI, native
  payload and exact image above. No token, QZ checkout or model was used in that probe. The host bound
  the seven declared slices and their current checks; phase 2 producer and reporter share the accepted
  phase 1 base, have disjoint writes, and both precede the join. Keep the 5,000-credit total planning
  limit, two implementation delegates at most and one final in-container review; do not retry an
  unchanged failure or replace a retained owner.
- The approved host-held credential is for this local run and verified resume only. No worker remote
  writes, workflow dispatch, engine socket, live cluster, product transfer or publication. The eventual
  PR identity is `feature/qz-3-local-kind` to `main`; the live reproducer must show two authenticated
  nodes with mutual visibility and a stable common leader. Only a separate 8.2 host grant can publish
  `qz/local-k8s-smoke` on the exact product head and send one assessment of the plan and sanitized
  journal to this Skalary session. No live PR, check or adapter capability is claimed at admission.

The approved launch stopped on the host (exit 1) before container creation:
`No plan matches slug 'standalone-2026-12-01-d1ead9-local-kubernetes-pilot'.`
The public launcher at `9376ea48` passes its documented folder-name argument to baseline lookup
as a plan reference. The full folder exists but is not a resolvable slug; `d1ead9` and
`local-kubernetes-pilot` each resolve the correct baseline but neither is the literal folder the
launcher subsequently requires. Read-only replay confirmed both sides at the unchanged Q.
The host retrieved the named token for the approved invocation; the transport did not run or
inject it. No named QZ container, model call, QZ implementation, cluster or remote write resulted.
This is not 8.1a success or a retained run to resume. Do not retry unchanged or bypass admission.

### Credential-free launcher repair qualification

The public launcher now selects its exact active inventory folder and passes that entry's canonical
ID to the unchanged criteria checker. `d8ed4f2b` contains the integration fix. The isolated pilot
publisher `bff9d7ddc858fd9c4ad344718d0e86d79474be53` is a direct child of `9376ea48`: only the
launcher and its owner manifest changed in the six-plugin payload. The read-only snapshot and image
retain all other plugin files. No product or qualification commits changed.

- Rootless image: `sha256:10d09c80d25033a99193351cc3ae0bc94b48c2d0648e0478a0ba6254585d7506`.
  Native payload SHA-256: `1e230ca4d10659ccaf4aeef7f0b966752c644253e591c998b96ea23b0f152791`.
  CLI version and executable digest are unchanged. The network-disabled build and 21 toolchain
  smoke cases passed. All 182 plugin files in the image matched the pinned Git blobs.
- The original launcher regression failed before the repair. On the repaired public entry, the
  real QZ folder passed plan selection; a missing grant, mismatched declared plan and dirty
  protected fixture still refused. Duplicate-owner and unapproved-write fixture checks passed.
- Without a token or network, the image's actual preparation script consumed a read-only Git
  bundle and the seven-slice declaration, checked out clean Q in `/work`, and recovered confirmed
  P. This is native/transport proof only, not hosted inference or QZ implementation.

The operator then approved the corrected runtime for the same bounded run. The public launcher
created exactly one rootless `skalary-ci-qz-qz-d1ead9-20261204-01` owner. The pinned hosted CLI
started and attempted to read the installed `container-coordinator.md` under `/opt/skalary/plugins`.
The CLI file-access check denied the read: `Permission denied because no interactive user response
was available.` Plugin discovery and tool permission were not permission to read that path.

The container stopped with **42**, before creating its coordination journal. The verified host
recovery packet reports `Accepted = false`, no journal or blocker event, and the original Q commit;
one usage sidecar reports `gpt-6.1-sol`, one user request and 5,135,950,000 nano-AIU. No QZ slice
was implemented or accepted, no real cluster was created and no PR or status was published.
Keep the stopped container and its recovery; the existing resume contract requires an exported
journal and exact blocker event and therefore cannot resume this attempt. Do not remove the owner
or start a replacement silently. 8.1a remains open. Any successor CLI permission change must stay
bounded to the required run paths and demonstrate an actual headless native guide read before a
new live attempt is admitted.

### Scoped headless access and replacement preparation

The previous named container remains stopped at 42 with no journal. The corrected owner loads
the same native companions and explicitly grants the CLI their immutable `/opt/skalary` root,
`/tmp/ci-state` (mapped input and result), `/tmp/ci-workers`, each declared foreign checkout,
and an optional admitted feed. It does not grant `/`, all of `/tmp`, or all CLI paths.
The host copies completion only from the new result location. No transport guard was removed.

The six-plugin backport is `e9a1ffc7fd9ca93b0f6bd7fa3f5be803bde49764`, native payload SHA-256
`476405bf5e665ef33176b9d7f2dc6bc19f547d4400ec83318066c82096ffe3a5`, rootless image
`sha256:c8d3eeadc9c3515a2869d010b51f2c553b7062ba905c738ea6eaf0e6b0e14807`. All 182 baked
files matched Git and all 21 network-disabled toolchain cases passed. CLI `1.0.119` is unchanged.
The integration branch's `podman-ci-path-smoke.py` drives the actual entrypoint and CLI with a
local model fixture, no real token and no external network. The old image denied the guide read.
The successor read the guide, manifest, mapped declaration, owner and peer repos and feed; ran
the native plan helper; created a Git worker checkout; wrote/read a worker file and wrote to the
result directory. An unrelated read-only mount was denied. No real review or completion result
was fabricated. Separate transport tests covered verified resume, feed delivery and duplicate refusal.
This proves the exercised permission paths, not live model decisions or delivery.

The operator approved replacement `qz-d1ead9-20261204-02` on that image, preserving owner 01.
The hosted CLI read the guide and mapped declaration, then stopped on a new path-consent request
while inspecting the installed CLI package. No implementation slice was accepted. The CLI
stopped at 42; recovery export then refused a changed runtime identity and the owner exited 70.
No valid recovery packet exists for 02. Its cache had acquired CLI 1.0.120 while the admitted
version was 1.0.119; no installed native plugin or system CLI file change was observed. The
preserved usage sidecar reports 26,894,240,000 nano-AIU and one user request. Keep both owners;
do not bypass the identity check, restart either container, or treat a usage file as acceptance.

**Offline follow-up, not a third run.** Integration fix `38ab931c` pins the bundled executable
and plugin versions throughout startup and export (`COPILOT_AUTO_UPDATE=false`), scopes access to
the root-owned CLI package, and commits the run's initial admission journal before the first
model turn. The pilot backport `0e28220da7c46f54015aa94c1b9ccbef523323e5` produced image
`sha256:7137a4d2ec87039e6417ee68c4d1d4dcf8bacd698727228e7ea75ea66445c7d0` and native digest
`fe3b672ad7f96554fd29fadd5edf3835ea3cb1d4bec800b6fdcd9f6b7da972e4`. The real offline CLI
read the guide, inspected the pinned package, reopened the actual journal and found the first
ready slice. A deliberate early stop exported the journal and blocker, without a completion
result. The unrelated mount remained denied. All 182 native files and 21 toolchain checks passed.
This image has not done hosted QZ implementation. A replacement needs its own exact-run admission.

### Run 03: Phase 1 retained; offline delegate qualification

The hosted parent `qz-d1ead9-20261204-03` on `7137a4d2` accepted `contracts`, `lifecycle`
and `checkpoint`. Both native general-purpose tasks started at `0931bb05898852deccc7b9deaccb5d264387956b`.
Both reported that temporary worktree writes were prohibited; neither produced a change. The
owner stopped at 42. The verified recovery packet for attempt `1cc6f243-5d49-41db-a092-1f1ad37f1405`
has a clean integration head `7167efde1216b8b50e355ee3e9255b143e07aa94`, a journal and
blocker, and `Accepted = false`. Its parent usage file reports 137,070,570,000 nano-AIU and
one user request. Keep this owner and the two earlier stopped owners. No Phase 2 result,
joined proof, terminal review, product transfer or publication occurred.

The successor puts worker worktrees in `/home/autopilot/ci-workers`, outside `/tmp` and the
integration checkout. The path grant replaces the temporary worker grant; it does not include
the whole home or a host mount. The unchanged predecessor denied the rehearsal at worktree
creation on the new path. With publisher `f94e025f3b73c34c703b7883fe134c475a7721cd`,
image `sha256:dca69eadbe3c0f95c70c64f2775fe461b94456fc3ee9e179b5f42f49f9030d37`
and native payload `7652493f5bdc1f5b89e053e984f723864e15552ab6e0a6c5e1aab2580506faf1`,
the production CLI dispatched an actual general-purpose task. Its own tool calls patched and
committed a new file in the assigned worktree. The commit had exactly the expected parent,
path and contents; the integration checkout stayed clean and the unrelated mount was denied.
All 182 native files matched Git, all 21 offline toolchain cases passed, CLI 1.0.119 unchanged.

This was a network-disabled, scripted-model rehearsal, not a fourth hosted QZ run or human
acceptance of 8.1a. The changed image cannot resume 03; a fresh run from the declared qualification
base does not inherit 03's journal or slice acceptances. Do not substitute its recovery head for
that base or treat a replacement declaration as a credential grant.

Prepared, not launched: `qz-d1ead9-20261204-04`, declaration SHA-256
`fdf3a15bf712777a38ae207b0790f9987dccd0d34f4548287dfc017b901d6cb6`.
The original QZ base, seven slices, checks, CLI, feedback destination and write limits are
unchanged. No credential was read for preparation; two of the three additional hosted
invocations remained at this point.

### Run 04: all seven slices accepted; terminal review incomplete

The hosted parent accepted the producer and reporter from their shared base, then the join
and handoff. Its first stop was a CLI `background_task_wait_timeout` (600 s). No reviewer had
started. Only one interrupted smoke-test fixture directory was dirty; no tracked source changed.
An explicitly approved same-owner resume restored all seven acceptances rather than redispatching
them. The sole `code-review:cr` task then started. Its initial shell command appended
`ls -la ../skills/cr` to otherwise valid Git and native-skill checks. From `/work`, that path is
not the installed CR plugin. The command was denied; a direct read of the actual native skill
succeeded. The reviewer returned incomplete, not a verdict on QZ code.

Verified stop: attempt `cfe7db5f-1989-4754-a5b3-ca90b058770f`, exit 42, event
`stop-42-07dccd0cde2d`, clean retained head `6a96d5a4eda5979b3a7907d9aab09e31ef3c61d6`.
No archive, accepted transport, live cluster, product transfer or publication. Preserve the
failed review event; a new run allowance does not make this same owner eligible for another
terminal review. The operator allowed up to five additional hosted invocations for the fix,
without changing the original total spending, source, credential or local-only boundaries.

On the unchanged 04 image, the real review child in a network-disabled rehearsal could execute
the Git and absolute-path prefix; appending only the relative lookup reproduced the headless
permission denial. No new directory or shell approval is required to read the installed skill.

On successor publisher `3d480721910eb42eabd12156c40694a6fb03fcc5`, the parent names the
absolute CR skill and exact repo endpoints; the CR agent resolves the link from its installed
file, not the consumer checkout. Image `sha256:1dc9e94d20b0da5b34bbf6b50172dc95781a19a31e265a35443566ad60413639`,
native payload `bb07d9bce405ef79b5a2b1da86a6fdf7d1481b9e8d40629466860a704831392b`,
CLI 1.0.119 unchanged. In the network-disabled fixture, `code-review:cr` read its skill, checked
HEAD, ran the native scope helper and inspected the Git diff; an unrelated mount remained denied.
All 182 native files matched Git and all 21 toolchain cases passed. No verdict was manufactured.
Prepared original-base run `qz-d1ead9-20261204-05`, declaration SHA-256
`6265b819b906ce7b3add0f6140fcf52634c38a045031836558b9b4a804dbf4c5`. Its seven slices and
checks match 04; it does not inherit 04's review or acceptances.

### Run 05: joined evidence exposed a timestamp defect

The corrected runtime accepted contracts, lifecycle, checkpoint, reporter and producer.
The join exercised the actual producer and reporter with stubbed transports. It refused
valid chronology before writing status: the JSON reader returned typed dates and the validator
passed them to a string parser, losing fractional seconds. Its owner was the already accepted
contracts slice; the join could not change it. Run 05 stopped at 42 without a terminal review.
Verified recovery: attempt `7ebcf328-6a3c-4d67-9c33-3df34664856c`, clean integration
`e2774c08bbeff41fac0e52584d3664f98aa53dd6`, retained join worktree, no publication.

In a separate network-disabled copy of that recovery, preserving typed timestamps fixed the
same-second observation ordering across JSON. A one-tick-short window and duplicate instants
still failed. The interrupted-replacement fixture also needed its missing private state file
outside the public evidence directory so the test reached attempt invalidation, not an earlier
path refusal. With just those two diagnostic changes the full producer-to-reporter join passed
in three independent processes. The recovered owner and product baseline were not patched.

Fresh run `qz-d1ead9-20261204-06` uses the same pinned runtime and original qualification base.
Declaration `2a905aeb9ad940f5076f8f7e37843a630487feafc665f01630d529b19fddfeba` adds the
fractional round-trip and interrupted-replacement checks at their owning steps and at the join.
No write scopes or protected criteria changed. Offline evidence does not close 8.1a.

### Why snapshot rounds replace implementation replays

| Hosted run | Container start to join dispatch | Container start to exit | Outcome |
|---|---:|---:|---|
| 05 | 32m 54s | 37m 52s | Join exposed fractional timestamp loss. |
| 06 | 27m 13s | 28m 44s | Join dispatched; CLI background wait timed out before a join result. |

The measured delay was predominantly **before** the test. Do not spend a hosted invocation
reimplementing contracts, cluster lifecycle or the producer/reporter to answer a join question.
The first isolated timed round took **10.2 seconds** from invoking Podman through exit, including
fresh checkout, mounting the two pinned corrections, exact-boundary checks, and the real joined
test with stubbed transports. It did not use a model, prove hosted timing, or produce a final review.
An independent `podman-ci-path-smoke.py --review-only` round took **39.1 seconds** from the host
driver through export. It exercised the actual native CR skill read, HEAD, scope helper and diff
against a loopback model, without starting an implementation delegate. It is not a review verdict.

Preparation recipe for the proposed snapshot (not a launch grant):

1. Keep P `af722050df40fe867a8fcfcc4a49b5a49edec18c` and Q `e9fdea3fe5a5920e863303f1699c81f0487ab673` unchanged. Recovery 05's bundle SHA-256 is `2a930ca6c71e6728ad92a66e71007e6d224f87444489e18f69025a28bd2155e7`; its clean integration head is `e2774c08bbeff41fac0e52584d3664f98aa53dd6`.
2. Relative to Q, recover the 22 product files only. Exclude both the old `plan.md` delta and run journal. Apply the corrected validator (`100644`, Git blob `5fa6d3a279e2f128f5ff0756765e302e4d17f917`) and add the corrected join (`100644`, `756da841d960c52f895556d6665a0eb7991a4056`). Keep diagnostic-only inputs outside the product. Confirm provenance, review the inventory and stop on unexpected differences.
3. Before adding **any** new planning metadata, the 23-path product-only overlay on Q has tree `e6ff20e57480227b0c3907b23788338d6a05e2dd`. SHA-256 of Git's LF-terminated `diff --cached --raw --full-index --abbrev=40 --no-renames <Q>` is `c1a2e47ad69f56675dcce05ce81df2a1ca19acf1262423a750317d03753bd5cd` (19 additions, four modifications, all final modes `100644`). This tree is not an executable plan or a claim that the product is complete. Pin the separate short-plan baseline and resulting clean commit S after joint confirmation.
4. Time an offline join from launcher entry through recorded result. Use the pinned image `1dc9e94d…` with network disabled and no credential; check out S, run the fractional/duplicate/one-tick-short regression and actual `Join.Tests.ps1`, and record exit and elapsed time. Spend a hosted start only for behavior that requires a real CLI/model (or an owner correction). Require a current complete-source review and return for sign-off, never a sum of unrelated green probes.

### Confirmed short campaign: prepared input

The Skalary baseline is `e57921c3d81af7ec86e5e8a4af784a3bf236a793`. In a separate local QZ
checkout, P1 `df20090ea7be67b7afaf7a1b4b814f842ba54060` introduces the confirmed one-step plan
(marker `sha256:03bcecad8826d76af146f3b83d789a3202f22c814d3ce06125591ff47ca840bf`).
Q1 `e2f1a81f2cefe6db994e7a7b019de06cc02a0d47` applies exactly the original twelve deletions.
Its direct child S `ae4cbeb25dcc69d1492647e4f575371a11f60655` adds exactly the 23 inventoried
product changes above. No prior execution journal or acceptance is present.

In the pinned network-disabled Linux image, a fresh checkout of S passed Contracts, Lifecycle,
Smoke, Reporter and Join in **20.5 seconds total**, with no remaining changes. A Windows-only
mock path separator failure is not part of this Linux proof. The prepared `--review-only` probe
took **34.1 seconds** through export: the native role listed all inherited product paths from
Q1 and inspected a `README.md` patch absent from the S-to-head diff. This is path and provenance
proof, not a clean code review. The live round must still bind the whole product review to I.

**Hosted short-01:** 751.15 seconds (12m31s) from invocation through recorded stop, not a
10-minute pass. The sole step passed and integrated. The native reviewer inspected the whole
product from Q1 at `c540f36f7e0253b21d11c1e0f14f8839396d6da8`; seven successful diff
requests used Q1 and no review tool was denied. Its verdict was **findings**, not clean:
candidate manifests were read from the mutable checkout, the evidence validator did not
bind issuer to run, and the zero-node kind failure lost the promised recovery path. Preserve
the clean recovery head `39fdfb0ed4e62fe5c0358f012c0ca7b8f2f4f478`. Any new attempt must
address these named defects on changed source; do not repeat review on the stopped owner.

**Short-02:** the six-file correction `f60e5588e0b34edb0b51a579db8b98924de1d13b`
and prepared S2 `83412972058bcacd3a8a2a4c391a3bd3cd7d7a32` have identical trees.
S2 is a fresh direct child of Q1, not a continuation of a reviewed run or imported journal.
All five focused Linux checks passed in a 15.3-second disposable preparation. The scoped
native reviewer completed on `7c080beafec5c7985c543f4a4f65e28c885308f6`, verdict `clean`,
with 16 successful Q1-bound diff reads. Container exit was 0 and archive head
`ac0941374794592310e9e3f048e08403b342ca3b`; the actual host launcher **failed** after
634.91 seconds (10m35s), so neither live transport acceptance nor timing passed.

With global/system Git configuration disabled on Windows, final host verification reported
109 modified files although S2's HEAD/index had not moved. The admitted `core.autocrlf=true`
made the same status empty; all differences disappeared with CR-at-EOL ignored. The fix in
`e8b7aabd` retains just the per-checkout built-in `core.autocrlf` for host status. It does not
ignore whitespace, disable the dirty check, re-enable external filters or rewrite files.
An offline replay of the retained packet passed after the fix; it is not a live acceptance.
The focused return fixture also rejected a genuine edit. Replacement publisher `5f3eeb52`,
image `sha256:b16eaabc6086ad77fbac5cd90fca6a60005076afda79d6633e10df202267b04f`,
payload `fc02886c40e8ac0ac4ce870a5a4d0a1c530516118ce1d626624b03d948fb0c94`, CLI unchanged.

**Hosted short-03: functional, review, host return and timing PASS.** The public launcher for
`qz-d1ead9-short-03` (attempt `808b8f71-4e1e-4973-94af-17880bc096bd`, declaration SHA-256
`77e305d2f2c6981e6edcd261353ae9681fba0baa4d58bcdfeb4ccd0571a65562`) ran from 06:36:47
through the recorded result at 06:44:31 CET on 2026-12-05: **464.35 seconds / 7m44s**.
It returned exit 0 with `Accepted = true`. The single step was accepted and the sole native
reviewer issued `clean` at `8a31309b5f5c33983a2246cced52828a08ab2710`, using Q1 in seven
successful diff calls. Six current checks covered contracts, fractional JSON timing, join,
candidate image provenance, cleanup ownership and the reporter head guard. The committed
terminal-success journal and clean returned archive head `2ea40ab089668aca9ff17bce1d0af9f924b75cb4`
are distinct from reviewed source. Q1..I product manifest `ce54bea3a9b70fdb4748775d55fe6ac747f586d90658e721df5a2421f79e6afe`
matches all 23 S2 product paths/modes/blobs; there were no product changes since S2.
No localhost fixture, live provider write or prior review was substituted for this return.
One successful hosted timing is not a latency guarantee. Stop repeating this qualification;
operator sign-off and separately authorized two-node/live-delivery work remain distinct.
The operator subsequently **accepted 8.1a and authorized preparing the local product head**.
This does not authorize live cluster operations, remote publication/checks, merge or deployment.

### Local product transfer (8.2, partial)

Product commit `cd57e96342d504cffb3005b36980a86fd94a600f` (T) is the sole child of P1 on
the local `feature/qz-3-local-kind` branch. Full P1..T matches the accepted **product-only**
Q1..I manifest `ce54bea3a9b70fdb4748775d55fe6ac747f586d90658e721df5a2421f79e6afe`,
including original and result modes/blobs. No qualification ancestry, checklist or journal
was transferred. All five Linux fixture suites passed on T in 15.1 seconds. Its separate
whole-product review found a Windows-only test bug: the mock in `Smoke.Tests.ps1` expected
a forward-slash path even though production uses `Join-Path`. This was reproduced on Windows;
it was not a live authentication failure. Keep T as the one-time transfer; any feedback fix is
a separate product commit requiring current tests and review.

`25dce78d6fc438c8b0bf9e22931bb0a67abb1c7b` (T2) is T's direct child: one line
normalizes path separators in that mock, with no production change. The Windows smoke,
contract and join checks passed. A fresh, network-disabled Linux checkout passed all five
fixture suites in **14.8 seconds**. A new independent CR on the complete P1..T2 delta
(23 paths, raw manifest `5d818b5913b599d1a359094ab1a9a81f9b71518dafe639d4c368e134224cd11c`)
returned `clean`; neither the prior I review nor the T review was reused. The local product
head is ready for the separately authorized live stage. These checks did not start a
Kubernetes cluster, run a live smoke, create a PR, publish a status, or deliver feedback.

### Disposable provider preflight (8.2, not live smoke success)

The operator authorized session-local verified tools, public pulls and owned local cluster
operations only. kind 0.30.0 and kubectl 1.34.0 are checksum-verified; the four pinned
Linux/amd64 dependency images are present in `podman-machine-default`. No shared provider
settings changed. The rootless engine is 6.2.1, client 6.2.0, with cgroup v2 and netavark.
T3 bound the actual absolute/`unix://` socket representations. T4/T5 tightened the kind
version check, treated valid pre-election states as nonconverged without weakening final
evidence, and guarded cleanup when startup has not yet recorded the built image ID.
T5 `f5786a50b2593e95e338b4aaca1abeab0593ef9f` passed the Linux fixtures, the read-only
provider guard, and an independent local product review.

Before creation, the real engine reported unprefixed 64-hex config IDs from both `image
inspect` and `images --no-trunc`. For the same present image, `--filter id=<bare-full-id>`
returned one match while `--filter id=sha256:<full-id>` returned none. Those representations
must agree at the Podman boundary before starting a run that depends on exact cleanup.
Neither image presence nor a passing mocked lifecycle qualifies deployment or teardown.

### Live two-pod success and intentional failure at T6 (8.2, local portions passed)

Product `4f21ff5ed7a3a623384ef332665d227c73b60931` (T6) normalized only the full bare
or `sha256:`-prefixed Podman config ID and selected images by their full bare ID. It passed
all five Linux fixture suites, the real rootless ID/connection check and a fresh whole-product
`clean` review. Its 23-path P1..T6 raw manifest is
`cd8ce4fe628025babce08bc5ad04e52ea241f37f3601b24992cc79760c4aa7e5`.

| Disposable run | Observed result | Owned cleanup |
|---|---|---|
| `qz-pilot-276769c679b3` (7m38s) | Ready PostgreSQL, RabbitMQ, Keycloak and two QZ pods. One Leader and one Follower, common leader and membership, eight stable observations spanning **12.684s**, required **10s**. Both pods returned **401** unauthenticated and **200** as Viewer. Built and deployed config ID both `sha256:67266b6ec70d45c5fa8ecf61fab24928a8487bb22f90c1adf29f8e3c7b5d8a4d`. | Stop and repeat stop passed. No run-labelled node, run-tagged image, tracked forward or private application inputs remained. |
| `qz-pilot-5344559bbf19` (5m24s) | In a separate Ready cluster, only its owned QZ deployment was scaled to one pod. Confirmed a single remaining pod; the real smoke refused and retained `inconclusive`, never success. | Same targeted teardown and repeat-stop checks passed. |

The product's real reporter validated the successful attempt `6561b444-414f-46cf-9e5a-49d3b367b960`
and its sanitized evidence SHA-256 `7257f5198ad4b16d1270ffacbaa0d85eeec82a4e6cba66dd2ace9548493c655a`
locally. No status was written. Per the successful-attempt contract, the independent one-pod
failure is not a green result and does not invalidate that separate successful attempt.

Read-only GitHub preflight: live `main` had advanced two commits to `4e3f4bb39afb92863ee4b11a003ff3c64f71fdec`;
no remote `feature/qz-3-local-kind` or matching PR, no configured Actions workflows, and issue 3
remained open. Complete trees showed one overlapping path, `docs/design-notes/.design-notes.md`;
an exact-blob three-way dry run merged it cleanly. The intended PR also carries P1's pre-existing
plan and Podman test prerequisite history, not just the P1..T6 product delta. Do not push without
separate host authorization, current ref checks and the project-owned reconciliation path.
The PR, exact-head status, replay and single terminal assessment are still pending.

### Live handoff complete (8.2)

The operator authorized the tested head, one unmerged PR, one exact-head success status and
the opted-in read-only assessment. The host published only `feature/qz-3-local-kind` at
`4f21ff5ed7a3a623384ef332665d227c73b60931` against `main` at `4e3f4bb39afb92863ee4b11a003ff3c64f71fdec`.
The project-owned pre-merge adapter at local operations commit `54183cf029883c5e6f550eaf1b83320d352ca8f3`
passed the bounded lost-response, duplicate, head-drift and missing-grant cases before the
real public Start/Tick chain. Operations, qualification and journal refs were not pushed.

- [jIRI-san/qz#5](https://github.com/jIRI-san/qz/pull/5) was observed open, unmerged, with
  auto-merge off. Its body references [jIRI-san/qz#3](https://github.com/jIRI-san/qz/issues/3)
  without closing it. The real reporter checked the PR head before and after writing
  `qz/local-k8s-smoke` status `60736395707` using successful live attempt `6561b444-414f-46cf-9e5a-49d3b367b960`.
- Chain `qz-3-local-smoke-4f21ff5e` moved from `waiting-for-checks` to `ready-for-human-merge`.
  The factory handed the original finished plan and sanitized journal to the admitted Skalary
  session at immutable snapshot `98e797f43c9aed084a5ce2da20c533e25658ffa2`.
  Key `68f794dc9f86fe52d094358021f30acdb44019ebe17aed61d7f618c90712b6b6` received one
  **no-change** assessment: these artifacts showed the clean local review and verified PR/check
  handoff, not an additional machinery defect or proof for other providers.
- Terminal replay returned PR 5 and the same assessment, `ReadyToSend=false`; the feedback
  metadata tip stayed `a7d4e3b600f5181e1772c571ac88c3d858160d24` with one dispatch and one
  admission. Remote re-read confirmed one matching PR and one successful status on the tested SHA.
  Nothing was merged or deployed. QZ delivery does not qualify App worker startup or retire either tool.

### Cutover gate 9.0: isolated automatic App startup, 2026-12-05

After completing 8.2, the operator authorized one isolated App startup probe using the
documented bare `autopilot` selector rather than the previously unsuccessful qualified name.
App **1.5.0** received `gpt-6.1-sol`, high effort, default context, interactive mode and the
clean `e9fdea3fe5a5920e863303f1699c81f0487ab673` qualification base. The candidate native
publisher was `5f3eeb524256bac4addf47fa12aaa9f1eb96d1c9`. Workspace
`c15f6ec1-66f4-4bc5-b989-aa52ec2e7f60` was created, but the App reported
`failed to start its Copilot session. The local workspace was kept.`
The retained checkout matched the requested base, with no untracked settings override or
same-name project agent. No first turn, effective agent/model/context or native helper call
was observed. Session inspection supplied no underlying error or pending trust prompt; no
CLI process log was created in the checked kickoff window. These observations do not identify
the underlying App error. Do not treat a manual wakeup as automatic kickoff or repeat an
unchanged probe. **9.0 remains open**; keep both sets of legacy tools until the App route is
qualified or the operator explicitly reconfirms a change to supported routes.

**2026-12-05 disposition:** the operator confirmed and authorized the Podman-only cutover
at `3cca1757`. Automatic App kickoff is still unqualified; the earlier failure was not
overridden or retried. The accepted Podman return, exact-head check and advisory replay
stand unchanged. From a fresh repository without `.github/`, a registry or consumer copies,
the external `5f3eeb52` payload created and validated a disposable plan, resolved review
scope, loaded terminal feedback and produced the project-owned factory setup preview.
This executor is independent of the two packages being retired. Existing consumer installs
are owner-managed; this closeout does not touch them or the QZ PR.

**Skalary-only retirement (`5c2dc07b`).** The fresh native catalog has 13 packages and neither
retired package. `NativePlugins.CleanConsumer`, `NativePlugins.ManagerFree` and
`FactoryFeedback.RetiredCommands` passed against the committed payload. The Linux container
return fixture archived without a learning commit and rejected unrelated changes after review.
Keyed terminal replay and named-consumer advice still passed. The native bundles, catalog and
publisher mirror regenerated without drift. No consumer migration, App retry or QZ operation.
