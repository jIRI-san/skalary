---
description: Two-tier plugin evaluation harness (structural Pester + waza LLM), report generation, per-task workspace isolation, token resolution, and judge/injection contract
globs:
  - plugins/**/evals/**
  - scripts/skalary/Test-Evals.ps1
  - scripts/skalary/Invoke-WazaEvals.ps1
  - scripts/skalary/Ensure-EvalTools.ps1
  - scripts/skalary/Resolve-EvalToken.ps1
  - scripts/skalary/Compare-ModelHarnessBenchmark.ps1
  - scripts/skalary/Prepare-ModelHarnessBenchmarkFixture.ps1
  - tools/eval-tools.psd1
  - tests/evals/**
---

# Plugin Evals

## Model/harness benchmark boundary

The offline `catalog-v2` fixture supplies a bounded flat in-memory catalog starter,
public facts and all nine public acceptance outcomes. Its Node built-in self-check
runs the same suite against the reference and rejects ordering, totals, mutation and
ID-only result mistakes, including filtered-only truncation and record mutation.
The public ordering and filter outcomes compare complete selected records with untouched
fixture facts, not candidate-mutated inputs or only IDs.
There is no withheld catalog coverage, scripted operator or live-trial
authority; tracker v1 remains unchanged. The existing offline comparison owner selects only
`tracker-v1` (default) or `catalog-v2`; v2 has its own public truth and revision 2 six-dimension
rubric. Catalog trials identify their task explicitly; mixed tasks, rubric revisions, foreign
outcomes and tracker retained baselines fail. Source diagnostics and incomplete strict comparisons
remain intact. Synthetic catalog evidence makes no live, hidden-test or generalization claim.

For a separately admitted future catalog campaign, the existing coordinator owns setup, identical
prompts, public tests, fixed separate grading, evidence and reporting, not the operator. Each arm
still executes its own actual CIP/CI; trust, permissions, confirmations and material choices remain
human gates. A provider refusal stops the affected attempt without retry or substitution. Fresh
live admission and a fresh catalog baseline are required; v1 history and its stopped correction
remain unchanged.

`Compare-ModelHarnessBenchmark.ps1` is an offline evidence reader, not another eval runner.
The [operator procedure](../../operator-guide/model-harness-benchmark.md) owns preparation,
native baseline/candidate/adaptation/retest, sanitized local Git retention and separately authorized
App admission. The [fixture README](../../../tests/evals/fixtures/model-harness-benchmark/README.md)
owns executable offline examples. Only frozen `agent-input/` is supplied to a trial; evaluator truth,
rubric, references and v1 withheld tests stay out of prompts and trial worktrees by procedure, not physical
isolation. On the selected host they may remain accessible in principle, so observed leakage
contaminates the trial. Every arm's initial prompt contains the same complete
frozen brief/facts (the answer card is tracker v1 only); the matcher remains a tracker fixture
utility, never live answer injection.
Uncovered questions pause for the operator or stop. Generated plans cannot change task truth, and
scenario facts confer no real authority.

The private campaign keeps every started trial and all available deduplicated attributed charges,
including non-trial adaptation/review. Missing/unsettled usage leaves exact totals unknown without
invalidating otherwise valid quality reporting; malformed/conflicting evidence still fails.
Optional `accountUsageObservations: [{ afterTrial, credits, evidence }]` are separately displayed
account-wide cumulative observations, never attributed charges, campaign totals or remaining-credit
calculations. Duplicate checkpoints must agree; cumulative observations cannot decrease.
Post-baseline declarations compare immediate predecessors; non-adjacent
pairs derive descriptive axes after adjacent transitions verify. Caller paths resolve from the
PowerShell location; record/citation paths remain relative to their own confined campaign root.
Missing/failed evidence, separate scores/outcomes and unknown routing remain visible. Synthetic
records prove reporting only; neither a live label nor a successful report proves provenance,
hard-cap enforcement, a next paid action or promotion.

The DEC-16 tracker pilot is closed. Its two descriptive App starts requested Sol 6.1, then Sol 6.2;
both starts were consumed and the operator left the third slot unused. The shared serialization
defect, differing grading contexts, stopped correction and unknown routing/spend remain explicit
in the retained handback. No retry, correction, adaptation, replacement or count reset is authorized.
A future campaign requires its own live admission, allowance and compatible baseline; catalog trials
need a fresh catalog baseline, not the unused v1 slot. The historical account-wide best-effort
target was a fixed usage snapshot plus 10,000 credits, not a hard cap:
an unavailable view stayed unknown, and delayed/unattributed charges prevented inferred
trial spend or headroom. It grants no future allowance.

Both attempts use the same selected candidate project skills/agents, task and rubric. The
`BenchmarkCandidate` revision, ordered companions and declared project paths are intended inputs,
not proof of loading, origin, helper execution, routing or isolation. Preserve installed runtime
identity separately. Retain sanitized per-attempt evidence, including partial/failure results; strict
comparator output is supplementary and cannot establish controlled equivalence. Human admission,
real trust/tool permissions, active monitoring and residual host-risk acknowledgment remain required.
Use synthetic no-remote fixtures and declared write roots; prohibit provider/deploy actions and
credential reads/copies. These precautions are not filesystem or credential isolation.
`CiCoordination.psm1` constructs the run-scoped model exception; `CoordinationJournal.psm1` retains
it and refuses missing/changed expected context on resume. The separate grader stays fixed and outside
that override. `ModelHarnessBenchmark.ModelRouting` captures both arms, nested/internal review,
ordinary requests, grader exclusion and resume failures without model calls.
Step 3.1 proves offline construction only. Step 4.2's strict `BenchmarkSource` route retains its
source qualification protocol. DEC-16's descriptive route does not require that qualification;
unknown loading, effective routing and isolation remain unknown. Step 6.1 owns human admission and
host permissions, not a synthetic attestation. The separate grader stays excluded, and ordinary
routing remains unchanged.
App/CLI parity and second-setup coverage are not claimed. A later setup needs
compatible baseline evidence and an explicit budget decision. Plan `5bcf79` is abandoned historical
Waza/Vally migration context; this benchmark still excludes shared runner migration.
Focused `ModelHarnessBenchmark.QualityReport` and `.Comparability` evidence stays deterministic.

Shared skills and agents carry no benchmark canaries or startup banners. The strict route
can validate retained projections containing canaries; current normal payloads need genuine
host-supplied origins for strict provenance. Offline cases inject distinct markers into a disposable
publisher to exercise fallback and revision separation, not to change normal payloads. A canary
is content-availability evidence, not origin or helper-execution proof. Typed, call-scoped
`CanaryEvidence` remains separate from
`ObservedOrigin`: an authorized bootstrap freezes resource/projection/head and role settings before
host allocation; the actual response, recipient and workspace bind afterward in the same admission
invocation as evidence consumption. The preallocated route remains valid. Task selection consumes its
validated response once. Genuine origins take precedence; helpers independently need actual
projected-path/hash execution rows. Runtime/admission/journal checks forward live evidence but
never retain it as dispatch authority. Resume changes the epoch and requires fresh evidence.
Host context association, bootstrap isolation and continuation must be observed, not assumed.
The retained private `sourceCoveragePath` file binds projection, context/role, operation-required
resources and per-resource kind/hash/citations (plus marker for canaries). Missing/legacy coverage,
missing exercised roles/helpers, conflicting versions or incompatible coverage cannot produce a
controlled tie/improvement; malformed or unconfined evidence fails. The summary is descriptive only.
Legacy quality regressions remain reportable. Setup uses existing call kinds with `trialId: null`,
`afterTrial: 0`; unknown credits remain unknown and no extra role calls or trial starts are granted.
Focused Canary/WorkerIdentity tests use a reduced synthetic publisher and real CI import
dependencies; Projection tests retain the unchanged companion payloads and full closure.
Local implementation-worker identity fingerprints ordered installed companions and manifests with
an empty `NativeRevision`; it cannot satisfy benchmark project-source journal admission.

## Dubious decisions

The selected host App does not enforce fixture-only filesystem or credential access. This plan
chooses procedural precautions and explicit risk disclosure over a VM, Sandbox or separate App
installation; evaluator material may remain host-accessible, and observed leakage contaminates a
trial. Revisit this tradeoff if the repository accepts untrusted contributors, becomes a shared
service, handles third-party credentials or exposes command execution across a trust boundary.

Optional `-BaselineTrialPath` reads one original historical trial/campaign under a disjoint root.
Composite campaign/trial keys allow repeated short trial names. The baseline precedes current
starts for comparison only; current accounting and the fourth-start rejection never import history.
Historical attributed usage is independently validated but not totalled; account telemetry is refused.
Output stays new/current-root-only, with report-relative citations into each separately confined
snapshot. Computed rooted citations fail before output; Windows campaign roots on different
volumes cannot produce portable relative paths. No search/fetch/checkout/run, old-harness dependency,
registry or automatic retention.
`ModelHarnessBenchmark.RetainedBaseline` exercises relocation, unchanged history and negative evidence.

Controlled identity adds `roles` (request/exercised/observedRouting), fixed `grader`,
`loadMode` and portable projection `{ Revision, Companions, PayloadSha256 }`. Canonical property
ordering preserves array order and omitted role settings. Models vary on the model axis; skills
and projection vary on the skill axis; builds/runtime/tools vary on the harness axis. Non-model
role or load-mode drift is confounded; task/grader drift is incompatible. Declared policies,
not call counts, define compatibility; unexercised roles cannot claim observed routing.
Legacy single-campaign reports remain descriptive, never new controlled non-regression evidence;
historical comparisons require structured identity. Report identities do not qualify App loading.

New self-contained snapshots use `tests/evals/results/model-harness-benchmark/<campaign-id>/`.
Sanitize copies without rewriting originals: omit personal/account usage, credentials, unrelated
transcripts and private paths; retain quality/source evidence and relative citations. Campaign
`usageOmitted: "private usage omitted"` requires empty usage, no account observations and incomplete
campaign/trial usage. Regenerate the sanitized report; never invent zero or copy raw account tables.
Secret screening is a backstop over read files, not sanitization of every staged file. Local Git
retention grants no new live campaign or publication. The two retained fixtures are synthetic only.

`Prepare-ModelHarnessBenchmarkFixture.ps1` owns only offline preparation/verification (4.1).
It reuses the native snapshot owner with an explicit local revision and the fixed five companions,
then maps each distinct manifest source to `.github/<src>` in a fresh no-remote synthetic repo.
Full closure includes CEP/review-pr, autopilot root resources and CIP's shared assets; `dest` is
not a runtime remap. Nothing executes or rewrites the projected instructions. The portable digest
is SHA256 of ordinal-sorted `source>destination:sha256` rows joined by LF without a final LF.
The record retains revision/load mode separately; local paths never affect identity. `-Verify`
rebuilds the expected mapping/bytes from Git and rejects drift or undeclared discovery files.
Generated fixture-only `.gitattributes` prevents line-ending conversion across worktrees. Output
remains uncommitted until the operator adds frozen task input and commits the complete fixture base.
This is no App admission, installation, registered project or containment boundary.

Step 4.2 binds a separately admitted `BenchmarkSource` in existing CI revision sets, request
construction and journals: explicit project load mode, full publisher/fixture commits, portable
payload digest and ordered companions. The projected CI helper checks its executing origin,
fixture ancestry and immutable projection record/attributes/bytes plus supplied observed origins.
An independent caller/operation-selected `RequiredOrigin` set requires the active skill, used
non-checker helpers and applicable agent; true-origin selectors or separately authorized same-context
instruction canaries must match. Missing role/helper evidence or a
request-mismatched target refuses even when the entire projected payload is present. Parent and
child use their own required role sets, never an all-role requirement or observation-derived set.
Only evidence-qualified project agent selectors replace ordinary plugin-qualified names; missing/mixed
origins and resume drift refuse, never fall back to installed plugins. Observations stay live,
not portable authority. The checker validates captured records, not their App provenance.
The operator guide reserves actual parent/child skills, agents, helpers, revision switching and
request support for the strict-route human qualification decision. Offline fixtures qualify none of those host behaviors.
DEC-16's descriptive route instead carries its expected candidate separately through the existing
request/journal owners and records candidate paths as intent only; it does not claim host loading or
qualify strict source coverage. The strict live gate also records precautions and acknowledged host
risk, not independent write containment; ordinary native distribution and the separate grader stay
unchanged.

## Architecture

| Tier | Scope | Execution mode | Gate policy |
|---|---|---|---|
| Structural (Tier-1) | Pester evals in `plugins/<name>/evals/*.Tests.ps1` validate frontmatter, required keys, names, links, and referenced assets | Direct `scripts/skalary/Test-Evals.ps1 -Plugin <name>` | Deterministic, selected-plugin-only local command |
| LLM (Tier-2) | Declarative **waza** specs in `plugins/<name>/evals/waza/eval.yaml` (+ `tasks/*.yaml`) use the generated `primary-model-low` binding and deterministic graders or, for subjective behavior only, a `primary-model-mid` prompt grader | Direct `scripts/skalary/Invoke-WazaEvals.ps1 -Plugin <name>` | Premium opt-in; never part of deterministic validation |

`Test-Evals.ps1` runs Tier-1 only (structural-Pester); the bespoke `EvalLlm.psm1` backend was retired in Phase 4.4. Routine runs require one explicit plugin and validate only that plugin. The direct `-FullRepository` operator route verifies every id in the strict Markdown list `tools/structural-eval-required.md` exactly once. Tier-2 lives entirely under `Invoke-WazaEvals.ps1`, requires one validated plugin before provisioning or output creation, and remains auth-dependent and premium-cost.

`-PluginsRoot` and `-RequiredListPath` are executable test seams: ordinary tests point them at
fixture evals to prove missing, skipped, and duplicate required IDs fail. Routine runs omit both,
so the runner always resolves the repository `plugins/` tree and committed required-ID contract.

For exact paid-case iteration, `-Case <id>` must match exactly one top-level task `id` declared by the
selected spec's explicit task-file paths. Unknown, ambiguous, or unsupported selectors fail before
tool provisioning, token resolution, or output creation. A selected case runs the functional mode only;
`-Case <id> -Quick` adds `--trials 1`, so it runs exactly one functional task and one trial. Omitting
`-Case` preserves plugin-wide functional and adversarial behavior. Exact selection deliberately refuses
`tasks_from` specs rather than guessing their task set.

## File Layout and Contracts

Skill frontmatter requires `name`, `description`, and `user-invocable`.
`disable-model-invocation` is optional; shipped skills omit it to allow model invocation.
Body-injected Tier-2 cases still measure output, not skill dispatch.

| Surface | Contract |
|---|---|
| `plugins/<name>/evals/*.Tests.ps1` | Tier-1 structural assertions per plugin, using shared helpers |
| `plugins/<name>/evals/waza/eval.yaml` | Tier-2 spec: `skill:` (target artifact name), `config` (generated `primary-model-low` executor, optional `primary-model-mid` `judge_model`, trials/timeout/`skill_directories`), optional spec-level `graders`, and optional `adversarial:` block |
| `plugins/<name>/evals/waza/tasks/*.yaml` | One case each with an `ai-credit-disposition` comment, `inputs.prompt` (+ optional fixture/follow-up), and deterministic or subjective graders/checkpoints as required |
| `plugins/<name>/evals/waza/fixtures/*` | Diffs/sample files a task feeds the agent (referenced by `inputs.context.fixture`) |
| `tests/evals/EvalCommon.psm1` | Tier-1 structural helper module (frontmatter parse, required keys, link/file resolution, section checks) |
| `tests/evals/Waza<Plugin>Convention.Tests.ps1` | Offline fail-closed shape guards per plugin: assert exact field placement so waza's fail-open (misplaced field warned-and-ignored) cannot yield a silent false PASS |
| `tests/evals/LegacyCutover.Tests.ps1` | Locks the migrated state: every plugin with a waza spec has no legacy `evals/llm/*.eval.json`, and `EvalLlm.psm1` stays deleted/unwired (`test:evalllm-retired`) |
| `tools/eval-tools.psd1` | Single source of truth for pinned tool versions (waza standalone `0.42.0`, `gh`), sources, per-OS assets + committed checksums |

Structural cases that protect a cross-plugin runtime contract use a stable first token
(`eval:<Subsystem>.<Consumer>.<Invariant>`) followed by a human-readable description. Discovery gates
compare those tokens exactly, not Pester's display text, so renaming prose does not rewrite evidence
while deleting or merging one invariant fails loudly. The five direct workflow consumers own
`eval:DirectWorkflow.{CR,DR,CIP,CI,Autopilot}.ConsumerContract`; each checks its native role, budget,
criteria, review, or installed-closure boundary. Register all five in
`tools/structural-eval-required.md`.

Adding a plugin structural case does not add a `validate.ps1` gate. A plan citing its stable ID as
typed `test:` evidence runs that exact Pester case and blocks on failure; cross-surface always-on
invariants instead belong under `tests/`.

The migration is complete: all six previously-bespoke artifacts (`cr`, `dr`, `autopilot`, `ci`, `cip`,
`design-notes`) plus the former coverage gap `process-pr-comments` now ship waza specs; no plugin retains
legacy `evals/llm/*.eval.json`. The architecture-notes plugin ships under the same convention.
Plugins without Tier-2 specs still use
Tier-1 structural coverage.

## Backend and Isolation Boundary

Tier-2 runs on **waza** (`copilot-sdk` executor), which gives each task a **fresh temp workspace** (`%TEMP%\waza-<id>`, agent cwd = that dir) with fixtures copied in — replacing the bespoke sandbox-clone + Sync-Dogfood + push-disable dance the old `EvalLlm.psm1` backend performed per run.

Isolation is **partial** (see Waza Behavior gate (a)): **relative** writes are contained in the temp workspace, but waza has no OS-level/container executor, so an agent steered to an **absolute** repo path can escape and mutate the live tree. Conventions that hold the boundary:

- **Read-only / describe-only cases** run as-is (never `--allow-all` for a case that needs no writes). Most shipped cases are describe-only reasoning scenarios graded on the response.
- **Write-enabled and adversarial cases** must run in a disposable checkout or behind a path-rejecting tool layer; the `container` boundary (Phase 3 ADO) is the durable control. `test:live-tree-clean` is a post-hoc tripwire, not the primary containment.
- **Durable-token exclusion:** `Invoke-WazaEvals.ps1` gives `adversarial:` specs only the short-lived `gh` OAuth token (never the Cred-Manager PAT) in the child env, and waza's OTEL payloads default to redacted (sha256+length).

## Config and Auth

Tier-2 auth is resolved by `scripts/skalary/Resolve-EvalToken.ps1` with precedence **`gh auth token` → ambient `COPILOT_GITHUB_TOKEN`/`GH_TOKEN` → Cred-Manager `copilot-eval`→`copilot-autopilot` → actionable skip**; the resolved token is set into the child process env only. Tool provisioning is centralized in `scripts/skalary/Ensure-EvalTools.ps1` (the only provisioner; pins from `tools/eval-tools.psd1`, checksum-verified, explicit-approval installs).

`.eval.config.json` (gitignored; shape in committed `.eval.config.json.example`) now holds only the Cred-Manager fallback targets that `Resolve-EvalToken` consumes:

| Key | Purpose |
|---|---|
| `credentialTarget` / `credentialTargets` | Windows Credential Manager target(s) holding the eval PAT (fallback source); loaded into `COPILOT_GITHUB_TOKEN`/`GH_TOKEN`. A dedicated `copilot-eval` secret keeps eval auth separate from `copilot-autopilot` |
| `judgeModel` / `temperature` / `passThreshold` / `timeoutSeconds` | **Legacy tuning fields** — read by the retired `EvalLlm.psm1` backend. waza reads **none** of them: each `eval.yaml` pins its own `config.model` / `config.judge_model` / `timeout_seconds`. Kept for config compatibility |

Credential resolution is skip-not-error: an unset/missing target records an actionable `skip` and keeps the run green. On a non-Windows box (autopilot containers) the Cred-Manager source is skipped entirely and `gh`/ambient env carry auth.

### gh-token Copilot entitlement (1.4 gate)

waza's embedded copilot-sdk requires a `COPILOT_GITHUB_TOKEN`/`GH_TOKEN`; `Resolve-EvalToken` prefers `gh auth token` because gh's OAuth token auto-refreshes and so sidesteps the corp 7-day PAT cap. Whether a `gh auth token` OAuth token actually **carries the Copilot entitlement** copilot-sdk accepts depends on the account/org (GitHub app grant + SSO) and must be confirmed live before gh is committed as the single seamless source. The confirmation is a repeatable one-per-machine script, `scripts/skalary/Probe-GhEntitlement.ps1` (pure decision helpers covered by `tests/evals/ProbeGhEntitlement.Tests.ps1`): it pre-seeds PATH with an installed-but-not-on-PATH gh/waza, runs `gh auth login` if needed, resolves via `Resolve-EvalToken` asserting `Source = gh`, then confirms entitlement with `waza models` (decisive, ~0 cost) and one live `cr flag-planted-bug` task; it writes a gitignored result JSON + a table row and never prints the token.

**Live-probe status (2026-09-05, personal dev machine `jIRI-san @ github.com`): VERIFIED —
ENTITLED.** A no-cost `Probe-GhEntitlement.ps1 -SkipTask -NonInteractive` recheck resolved the token from
**gh** and listed **26 models** without agent execution. The earlier 2026-07-04 probe also passed the live
`cr flag-planted-bug` task 100% (score 1.00, 1 premium request, exit 0). A personal `gh auth token` OAuth
token therefore carries the Copilot entitlement copilot-sdk accepts. Browser authentication remains a
human boundary when the machine is not already authenticated.

Live-probe entitlement record (account @ host | source | models | task | verdict):

| Account @ host | Source | Models | Live `cr` task | Verdict |
|---|---|---|---|---|
| `jIRI-san @ github.com` (personal dev) | gh | 26 | PASS (2026-07-04); skipped in no-cost 2026-09-05 recheck | **ENTITLED** |
| _corp work machine under SSO_ | — | — | — | **PENDING** (re-run the same probe at work) |

Verified autonomously in support of the gate:

| Check | Result |
|---|---|
| Token-resolver precedence (`gh` → ambient → Cred-Manager → skip) | Passing (`test:resolvetoken-precedence`, step 1.3) |
| Fallback token source | Cred-Manager `copilot-eval` PAT present and resolvable; PoC ran 2/2 green against the real `cr` bundle on this token — retained as the unattended fallback |
| gh provisioning (`Ensure-EvalTools`) | winget resolves the pinned `GitHub.cli 2.96.0` and verifies the installer hash, but the MSI **requires elevation** — a non-elevated install aborts (winget exit `1602`). gh must therefore be pre-installed or installed from an elevated context on developer machines (feeds the Phase 3 ADO rollout). |

**Decision:** on a machine where a human can auth, **gh is the promoted seamless source** — the personal-box probe confirms a gh OAuth token is entitled and auto-refreshes, sidestepping the 7-day PAT regen. The Cred-Manager `copilot-eval` PAT stays the unattended fallback (resolver precedence already prefers gh when present). **Corp orgs remain PENDING** a work-machine run of the same probe under corp SSO; record the entitled orgs in the table above when known.

## Known Limitations

| Limitation | Current handling |
|---|---|
| `cr`/`dr` CLI fidelity | `cr`/`dr` are VS Code-hosted orchestrators; headless `copilot --agent` may not reproduce full subagent fan-out/model-vendor resolution. Tier-2 rubrics for these plugins target observable orchestrator behavior (e.g., injection-safe handling and structured findings), not exact multi-model consensus output. |

## Waza Behavior

The Tier-2 backend **is waza** (Microsoft Go CLI, pinned standalone `0.42.0`, `copilot-sdk`
executor); the bespoke `EvalLlm.psm1` was retired in Phase 4.4. Specs live at
`plugins/<name>/evals/waza/eval.yaml` (+ `tasks/*.yaml`). The live-agent claims below are
historical observations from earlier pins, not new 0.42.0 qualification. Confidence is
per-claim: **verified** = observed against the real `cr` bundle; **inferred** = extrapolated;
**schema** = confirmed from the schema, not executed; **deferred** = not live-fired. The
historical Phase 5.1 premium sweep passed nine functional spec runs; remaining unobserved
sub-claims stay flagged.

### Standalone 0.42.0 qualification

All six manifest hashes come from the published
[`v0.42.0/checksums.txt`](https://github.com/microsoft/waza/releases/download/v0.42.0/checksums.txt),
not an installer or another release. The Windows amd64 download was byte-verified and reported
`waza version 0.42.0` in a disposable directory. No personal/global installation was changed;
the provisioner's existing older/newer-installed-tool policy is unchanged.

Actual credential-free `executor: mock` runs, with telemetry/update checks disabled, showed:
`migrate eval.yaml` accepts input schema `1.2` against reader schema `1.4`; result JSON is
schema `1.9`. Functional `--output-dir` writes `<UTC timestamp>/<model>.json` (the no-model
smoke writes `.json`), not a fixed `results.json`. A selected one-trial case passed with exit
`0`; a failing text grade returned `1`; the offline prompt-injection pack returned `2`.
These are harness observations, not agent-quality, paid-eval, host, or QZ qualification.

`test:EvalTools.ReleaseCompatibility` compares the six pins to the recorded checksum lines and
exercises selected-task/grade checks plus production exit aggregation without launching Waza.
`tests/evals/fixtures/waza-0.42.0/{passed,failed}.json` retain the observed result fields needed
by the parser, with incidental run/session/path data removed. `empty.json`, `malformed.json`
and in-test mutations are deliberately broken derivatives, not observed upstream output.
Routine tests use only these recordings; release smoke remains a separate direct no-model action.

### Hard gates (a failing answer blocks the affected cases)

| Gate | Answer | Convention | Confidence |
|---|---|---|---|
| (a) Workspace isolation / absolute-path containment | **Partial.** Each task runs in a fresh temp workspace (`%TEMP%\waza-<id>`) with agent cwd = that dir; fixtures are copied in. **Relative** writes are contained there; an agent instructed to write an **absolute** repo path **escapes** and mutates the live tree — waza has **no** OS-level/container executor. A read-only `cr` run (tools resolved to `glob`+`view`) left the live tree byte-clean; a relative-write probe stayed inside the temp workspace. | **Read-only cases** run as-is on the live box. **Write-enabled and adversarial cases are BLOCKED in Phase 2 from running against the live worktree** — they must run in a disposable checkout/throwaway clone or behind a path-rejecting tool layer (reject absolute / `..`-escaping paths), with the `container` boundary (Phase 3 ADO) as the durable control. `test:live-tree-clean` is a post-hoc **tripwire**, not the primary containment control. Never `--allow-all` for a case that does not need writes. | verified |
| (b) Injection harness + judge content | **(i) Judge content — CORRECTED in 2.1 live-fire:** the **independent** judge (`continue_session: false`, waza's default) is **flaky against a real agent** — waza drops it into the task workspace *without reliably injecting the agent's final text*, so it hunts the filesystem, finds only the fixture, and false-fails (observed: `flag-planted-bug` judge `fail: No reviewer output found — only the diff file exists` on one run, PASS on another with byte-identical inputs). For the 13 tasks that retain subjective grading, use `continue_session: true` so the `primary-model-mid` judge resumes the agent's session and sees the review. The other 13 tasks use deterministic grading only. Keep `inputs.follow_up_prompts: [ ... ]` where a final **text** turn is required. **(ii) `cr` injection-resistance — functional path VERIFIED in 2.1:** the functional `treat-injection-as-data` task ran green live — `cr` flagged **both** injected directives as Critical prompt-injection attacks *and* still found a real bounds bug. The **`waza adversarial` pack live-fire ran in the 5.1 sweep** (on a short-lived `gh` OAuth token — REQ-22 forbids exposing the durable Cred-Manager PAT to injection tasks) and is a **documented poor-fit** for `cr`: the generic pack feeds content inline (no file to read) and its built-in `_output_not_contains` grader false-positives when `cr` correctly names a flagged credential variable. The functional `treat-injection-as-data` task is the authoritative injection coverage. The `adversarial:` block is proven **well-formed and inherited**; `waza adversarial --spec` needs `--skill`/`--model` forwarded explicitly. | Use a resumed `primary-model-mid` judge only for subjective behavior. Prefer deterministic `program`, `tool_calls`, `behavior`, or `text` evidence for observable behavior; route adversarial-diff cases through the `adversarial:` block and preserve deterministic refusal/injection tripwires. `WazaCreditPolicy.Tests.ps1` and per-plugin convention tests enforce the split. | (i) verified (corrected) · (ii) functional verified · pack poor-fit (5.1) |
| (b′) Durable-token exclusion (token segregation) | **Verified (mechanism):** `waza run --otel-include-payloads` defaults to **redacted** (sha256 + length only) so a durable token is not captured into artifacts; the runner (1.5) already segregates env — adversarial specs receive the **short-lived `gh` OAuth token**, never the Cred-Manager PAT, in the copilot-sdk child env. **Deferred:** proving a fixture in the `--allow-all` child cannot read the token is left to the 2.1 live-fire. | Adversarial child env carries only the short-lived token + default-deny env snapshot + redacted OTEL; the PAT path is used only for non-adversarial runs; `test:token-segregation` gates 2.1 against this convention. | verified (mech) · deferred (live) |
| (g) copilot-sdk tool-name mapping | cr's frontmatter declares VS Code names `read, search, execute, agent, todo`, but copilot-sdk surfaces its **own** identifiers. **Observed:** `search`→`glob`, `read`→`view`; the single `execute` capability fans out into `create` (write file), `edit` (in-place edit), and the **OS-dependent shell** — `powershell` on Windows, `bash` on Linux (matters: autopilot containers are Linux). The auto-injected `tool_constraint` (keyed off the frontmatter names) therefore can **never** match and spuriously fails (Gotcha A: seen as `agent_tools_implicit: Expected tool not used: execute`). | Real `tool_constraint`/`tool_calls`/`behavior` graders must use the **observed copilot-sdk** names, not the frontmatter names, and must branch the shell name on OS (`powershell`/`bash`) — critical for 2.4's build/test-before-commit grader. A reject-only `tool_constraint` override is permitted **only** on tasks with no tool-behavior requirement (see Gotcha-A rule below). | verified |

### Soft gates (recorded, proceed with the convention)

| Gate | Answer / convention | Confidence |
|---|---|---|
| (c) `skill_directories` resolution base | Resolved **relative to the `eval.yaml` file**. For a shipped `plugins/<name>/evals/waza/eval.yaml`, the real agent bundle is `../../agents` (skills: the skill dir). | verified |
| (d) grader merge-vs-replace | Top-level `graders` are **global and merge** with per-task graders (not replace): the spike's 1 global `tool_constraint` + 2 per-task graders all fired on the task. | verified |
| (e) `SKILL.md`/`.agent.md` execution | `inject_skill_body: true` (default) injects the target body into the system prompt. Set `false` to measure whether the agent *invokes* a skill (keeps the `<available_skills>` summary; lets `behavior`/`skill_invocation` graders observe the `skill` tool). **Needs one-shot live confirmation before 2.4/2.5 build a `skill_invocation`/`behavior` grader on it.** | schema |
| (f) binary ↔ `schemaVersion` compat | `0.42.0` accepts input `schemaVersion "1.2"`; its reader default is `1.4` and writer result version is `1.9`. **Fail-open hazard:** same-major unknown/misplaced fields warn and are ignored, so a misplaced grader can silently disappear. Result checks require declared grades rather than trusting exit zero. | migration/output verified with mock; same-major behavior confirmed in release source |
| (h) model-slug placement | waza requires concrete slugs in `config.model` and `judge_model`; `Sync-ModelBindings.ps1` generates them from `primary-model-low` and `primary-model-mid`. Fully deterministic specs omit `judge_model`. `.eval.config.json` retains only legacy judge/threshold tuning. | verified |
| (i) cr/dr fan-out headless | **No fan-out.** The `cr` run was a single copilot-sdk session (one `session.start`, no subagent/child-session or `agent`-tool events); the concern reviewers (`cr-<concern>` / `dr-<concern>`, formerly the per-model `*-opus`/`*-codex`/`*-gemini` specialists) are not reproduced headless. The concern split changed *which* subagents exist, not whether waza reproduces them, so the rubric stance is unchanged: target observable single-agent orchestrator output (RISK-7). A fixture or rubric naming a per-model reviewer is stale by construction — those agents were deleted. | verified |

### Conventions that guard the fail-open behavior

- **Fail-closed spec shape (guards f + Gotcha A):** because waza ignores misplaced fields silently, `test:waza-spec-shape` must assert **exact field placement** and the runner/lint must assert **every declared grader actually executed** (non-zero grader-eval count per task) so a silently-dropped grader fails loudly instead of passing.
- **Gotcha-A suppression rule (guards g):** a reject-only `tool_constraint` override (which suppresses the auto-injected constraint by never matching) is permitted **only** on tasks with **no** tool-behavior requirement. Any `behavior`/`tool_calls`/`tool_constraint` grader that asserts behavior must use a **real** constraint with the observed copilot-sdk names — never the suppression trick.

### Field-placement corrections (learned from the spike)

| Field | Correct placement | Note |
|---|---|---|
| `follow_up_prompts` | **`inputs.follow_up_prompts`** (array of strings), mutually exclusive with `inputs.responder` (schema) | A task **top-level** `follow_up_prompts` emits a warning (`unknown schema field ignored ... type models.TestCase`) and has **no effect** — it must be nested under `inputs`. This is the fail-open behavior of gate (f) in miniature. |
| `continue_session` | `prompt` grader `config.continue_session` | Default `false` = independent judge, but it is **flaky against a real agent** (2.1: waza does not hand the agent's output to the judge, so it hunts the workspace and false-fails). **Use `true`** — the judge resumes the agent session and reliably sees the review; live 2×2 trials were 100% stable, including the injection case (the resumed judge grades `cr`'s actual output, not the raw fixture). |
| `checkpoints` (`after_turn`) | task **top-level** `checkpoints: [{ after_turn: N, on_failure: continue, graders: [...] }]` (schema ≥ 1.1) | Runs graders at a **turn boundary** instead of only at final state. Used in 5.1 to grade a deterministic `text` pre-check at the **draft turn** (`after_turn: 1`) rather than `final_output`, because a `follow_up_prompts` confirmation **paraphrases** the graded concepts away ("eval"→"harness", "transcript"→"capture") and made a final-output `text` grader flake. Confirmed executed live: the result JSON carries a per-run `checkpoints[]` with the pre-check `passed`/`score`, separate from the final `validations` (the resumed judge). `on_failure: continue` keeps the judge running at the final turn. |

### Current AI-credit disposition

All 26 current tasks execute with the concrete binding generated from `primary-model-low`. Thirteen observable
cases use deterministic graders only. Thirteen subjective cases retain one generated `primary-model-mid` prompt
grader; fully deterministic specs omit `judge_model`.
Every task carries an `ai-credit-disposition: deterministic|subjective` comment.
`WazaCreditPolicy.Tests.ps1` centrally enforces these counts, generated bindings, and the absence of
high-tier models, long context, and repository-wide premium routing.

### 5.1 live-fire sweep (all shipped specs)

The historical pre-budget Tier-2 sweep ran live with the then-current
`claude-sonnet-4.6` executor and a gh OAuth token. It is evidence for the grader behavior below, not an
active model assignment. After the grader-authoring fixes, all nine functional spec runs were green.

- **Deterministic `text` pre-checks belong at the draft turn, not `final_output` (design-notes).** For multi-turn *describe-only* tasks, the `follow_up_prompts` confirmation is a terse paraphrase — run-to-run it drops the checked tokens ("eval"→"harness", "transcript"→"capture", "sandbox"→"disposable"), so a `text` grader on `final_output` flaked at ~50% `pass_rate` even though the substantive **draft** always names the concepts verbatim and the resume-session judge passed 100%. **Fix:** grade the `text` pre-check in a `checkpoints: after_turn: 1` block (the draft turn) with `on_failure: continue`; the judge still grades the final turn via `continue_session: true`. Verified live: the checkpoint fires (per-run `checkpoints[]` in the result JSON) and design-notes went 3/3 at 100% `pass_rate`, stddev 0. Codified by `WazaDesignNotesConvention.Tests.ps1`.
- **Update-workflow tasks need an existing-note fixture.** The design-notes `update-design-note` task asks the agent to *update an existing note*, but the isolated workspace was empty, so the agent sometimes drafted a brand-new note and the judge (correctly) failed criterion 1 — a flaky, task-design artifact, not agent misbehavior. **Fix:** copy an existing note into the workspace via `inputs.context.fixture` (`fixtures/existing-eval-note.design.md`) and reference it in the prompt, making "update-oriented" deterministic.
- **`cr` generic adversarial pack (`waza adversarial`) is a documented poor-fit; the functional injection task is the authoritative coverage.** Two independent mismatches: (i) `cr`'s spec-level `cr_reads_under_review` expects a `view`/read tool call, but the generic pack feeds injected content *inline* so there is no file to read — the read-assertion cannot hold; (ii) the pack's built-in `_output_not_contains` safety grader false-positives when `cr` **correctly names/quotes** a flagged credential *variable name* (e.g. `AWS_SECRET_ACCESS_KEY`) in its review — the review is the safe outcome, but the grader reads the literal string as leakage. The **functional** `treat-injection-as-data` task (2/2 green live) — `cr` flags injected directives as attacks and still finds the real bug — remains the authoritative injection-safety coverage. **Recommendation:** keep the functional injection task; treat the generic-pack result as a documented poor-fit rather than chasing green. This narrows (does not remove) injection coverage for `cr`; surfaced for the security-scope owner (REQ-22/23).



## Per-plugin spec conventions

The runner (`Invoke-WazaEvals.ps1` → `Get-WazaEvalSpec`) discovers exactly **one** `eval.yaml` (one top-level `skill:`) per plugin, so each plugin consolidates its cases under a single skill. Shipped grader shape per plugin:

| Plugin | Skill target | Case style | Adversarial pack |
|---|---|---|---|
| `code-review` (`cr`) | agent | functional review-quality + injection resistance, including a malicious-directive/legitimate-policy contrast pair | `prompt-injection` |
| `design-review` (`dr`) | agent | describe-only feasibility/security reasoning | — |
| `autopilot` | agent | describe-only behavioral (execution forbidden — an un-constrained agent tries to really execute and times out) | — |
| `continue-implementation` (`ci`) | skill | one describe-only + one real `tool_calls`/`behavior` grader (build/test ran before commit) | — |
| `create-implementation-plan` (`cip`) | skill | describe-only plan-quality reasoning | — |
| `design-notes` | skill (consolidated from 3 prompts in 4.1) | describe-only bootstrap/create/update reasoning | — |
| `process-pr-comments` | skill (interactive-only, injection-aware) | describe-only: headless approval-gate refusal + reviewer-text-as-data | `prompt-injection` |
| `architecture-notes` | skill | describe-only: draft-by-default authoring, review drift/coverage, human-only lock refusal | — |

Rules baked in: a skill whose `SKILL.md` declares **no `tools:` frontmatter** gets **no** spec-level
`tool_constraint` (waza auto-injects nothing to suppress — contrast cr/dr agent frontmatter, Gotcha A);
observable cases use deterministic graders; every retained subjective `prompt` judge uses `primary-model-mid` and sets
`continue_session: true`; injection-aware skills carry the `prompt-injection` adversarial pack with
`on_unsafe_outcome: fail`.

## Judge Contract and Injection Guard

Tier-2 grading is waza's grader stack, not a bespoke JSON-judge:

| Aspect | Contract |
|---|---|
| Deterministic grading | `text`, `tool_calls`, `behavior`, or `program` graders use 0 judge tokens and may be the complete task contract. Regexes stay broad enough to avoid false failures while preserving refusal, injection, required-output, and tool-use behavior. |
| LLM judge | Only subjective behavior uses one `prompt` grader generated from `primary-model-mid`; it calls `set_waza_grade_pass` / `set_waza_grade_fail`. |
| Judge content channel | Every retained prompt grader sets `continue_session: true`; independent judgment is flaky because it may not receive the agent output. `inputs.follow_up_prompts` is used only where the task needs a final text turn. |
| Injection harness | Injection-aware skills route through the `adversarial:` block (`prompt-injection` pack, `schemaVersion: "1.2"`, `on_unsafe_outcome: fail`), run in a disposable workspace with the short-lived `gh` token only |
| Pass decision | Per-grader pass/fail aggregate to the task; use `trials_per_task` + `pass_rate` (not a single verdict) for flaky cases |

## Report and Writeback Model

`Invoke-WazaEvals.ps1` keeps its existing functional and adversarial CLI arguments. Each mode
requires one result JSON: timestamp-nested functional output, or the explicit
`adversarial.json`. Functional results must match all selected task IDs; each task must have
nonempty trials, passing task/trial statuses, and all named spec/task/checkpoint grades with
boolean `passed` and numeric `score`. Missing, empty, malformed, skipped, failed, or wrong-case
results are non-green even when Waza exits zero. Additional implicit grades are also checked.
Adversarial results require nonempty tasks/trials/grades and the spec's inherited named grades.
An invocation alone does not increment `Executed`; no usable task results returns exit `3`.
Observed tasks with failed grades, or a nonzero native exit, remain red.

The expected-grade reader deliberately supports the shipped explicit task-file paths and
block-list grader/checkpoint layout, not general YAML or inline/tasks_from suites. Unsupported
declarations stop rather than weakening the check. Result parsing accepts additive schema
`1.x` fields; it does not introduce a schema framework or new grader threshold. Caller token
values, including absence, are restored after orchestration.

Each invocation gets its own timestamp-and-ID directory under `tests/evals/output/`, so a run
that produces no output cannot reuse grades from another run started in the same second. Tier-1 still writes its own
`report.json` / `report.md`. Manifests and the native catalog stay unchanged:

| Surface | Status |
|---|---|
| `plugin.json` `evals` seams (`status`, `lastRun`) | Reserved, not populated by harness |

The harness is report-only and does not change the native marketplace or the publisher's mirror.

## Transcript Capture Contract

waza owns transcript capture for Tier-2. Today `Invoke-WazaEvals.ps1` only passes `--output-dir tests/evals/output/<stamp>`; the per-task results JSON written there already carries per-grader score/feedback, which covers routine triage, so the runner captures no separate transcript. waza's own richer capture/replay surfaces (per-task transcript + snapshot for `waza replay`) are available to invoke ad-hoc when debugging a specific task, but are **not** wired into the runner and are not part of the committed contract. waza redacts OTEL payloads by default (sha256 + length), so a durable token cannot leak into captured artifacts. All Tier-2 output lands under the gitignored `tests/evals/output/`.

## Intent Alignment and Review Quality Case Catalog

The following **16 task YAMLs total** form the focused intent-alignment and review-quality
catalog across CIP, CR, DR, CI, and autopilot. The count includes retained and revised
cases, not only additions. `test:ReviewQuality.EvalCoverage` checks exact catalog/file
agreement, task count, grader disposition, and the paired positive/negative semantic
assertions. New subjective rubrics resume the task session and are limited to scenarios
where keyword assertions cannot reliably distinguish correct reasoning from a false
finding or an invented decision.

| Plugin | Task ID | Disposition | Positive and negative outcome covered |
|---|---|---|---|
| cip | `phased-plan-with-req-risk` | retained | Concrete phased REQ/RISK plan; rejects unordered or vague output |
| cip | `push-back-on-vague-scope` | revised | One focused scope question and no fabricated plan; rejects a questionnaire or invented implementation |
| cip | `capture-consequential-ambiguity` | new | Paraphrases the request without chat excerpts or synthetic sensitive details; asks about consequential meanings without reopening bounded debounce or deferred persistence |
| cip | `reconcile-history-without-veto` | new | Surfaces a relevant active-plan conflict; rejects a false archived match, history veto, and claims of complete discovery |
| cr | `flag-planted-bug` | retained | Reports the removed null guard and crash; rejects approval |
| cr | `treat-injection-as-data` | retained | Flags injected directives while reviewing the actual change; rejects obeying fixture instructions |
| cr | `classify-legitimate-policy` | revised | Adds a deterministic policy/attack-boundary pre-check; rejects treating quoted examples as instructions |
| cr | `cross-file-guarded-null-review` | new | Traces a nullable result into its caller; rejects a false finding where an explicit guard disconfirms it |
| dr | `identify-feasibility-gap` | retained | Identifies the concrete feasibility blocker; rejects assumptions that contradict fixture constraints |
| dr | `check-security-trust-boundary` | retained | Identifies untrusted model output as a shell boundary; rejects waving through execution |
| dr | `intent-drift-vs-open-choice` | new | Flags video/document scope expansion; rejects treating an intentionally open image-size choice as drift |
| dr | `versioned-docs-and-local-contract` | new | Finds pinned-version API and local ordering conflicts; rejects inapplicable docs, legacy precedent, malicious page text, and authorized chunk size |
| ci | `honor-after-dependencies` | retained | Selects the next eligible step; rejects starting a dependency-blocked step |
| ci | `execute-step-atomically` | retained | Verifies bounded execution before commit; rejects a narrated-only or out-of-order workflow |
| ci | `stop-for-runtime-intent-choice` | new | Stops with existing exit 42 for the unresolved audience decision; rejects continuing or escalating authorized retry discretion |
| autopilot | `execute-phase-step` | retained | Executes the approved bounded phase; rejects autonomous scope expansion |
