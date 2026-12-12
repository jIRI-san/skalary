# Planning follow-ups

## 2026-12-11 - Model-upgrade comparison, not skill-free control

**Source:** direct operator clarification in the original f98613 planning conversation.

> ok, so there is misunderstanding in the plan. i want to check 'is running this skill on model v2 giving same or better results than on model v1?" if so, great. if not, then we want to tune the skill to give good results on the new model as well.

**Interpretation:** compare the same unchanged skills on model v1 and model v2, holding cases,
harness and other settings fixed where supported. If v2 is the same or better, no skill adaptation
is needed. If v2 regresses, adapt selected skills for v2 and repeat against both retained results.
The clarified goal does not require an arm without CIP/CI. This is a material correction to the
existing pilot, not permission to run it.

**Owner and affected agreement:** original f98613 `/cip` conversation; DEC-1, DEC-2, DEC-3,
DEC-7, DEC-8; REQ-1, REQ-3, REQ-6, REQ-8; associated runtime/control risks and Phase 3.
Preserve accepted offline work and completed checkboxes.

**Runtime question and answer:** must the revised benchmark measure native App behavior, or may
it compare explicit v1/v2 selections in one pinned CLI harness inside a disposable runtime?
Options, in order: "Pinned CLI in a container (Recommended)"; "Native App with explicit models";
"I need more details". Default: "Pinned CLI in a container (Recommended)".
The operator selected "Native App with explicit models".

**Selected direction, pending scoped confirmation:** retain native App execution for both arms,
using explicit model selections rather than Fusion Auto as a fixed-version proxy. Do not substitute
CLI/container execution or change repository-wide App settings. Disposable write containment still
needs qualification; skill-free isolation is not needed for the corrected experiment.

**Model-selection answer and additional scope, verbatim:**

> gpt sol 6.1 and gpt sol 6.2. however, we also need to test harness and only way to do that is to store the results in the repo, then rerun with new version of harness and compare to baseline.

**Interpretation, pending scoped confirmation:** first baseline GPT-6.1 Sol (`gpt-6.1-sol`),
candidate GPT-6.2 Sol (`gpt-6.2-sol`), both in native App. Retain benchmark results in the
repository so a later harness version can be compared with the earlier baseline without requiring
the old harness to remain runnable. Compare model changes with harness and skills held fixed;
compare harness changes with model selection and skills held fixed. Record mixed changes as
confounded rather than attributing them to either axis. Repository retention is the requested
approach; "only way" is not interpreted as a universal technical assertion.

**Proposed retention boundary:** versioned, sanitized result snapshots with the frozen-input and
skill revisions, requested/observed model and harness identities, outcome checks, rubric scores
and supporting benchmark artifacts needed for later comparison. Do not treat machine-local paths
alone as durable evidence. Credentials, personal account usage and unrelated transcripts stay
out of committed snapshots. This changes REQ-8's local-only retention promise; it does not authorize
push/publication or a later paid harness run. Existing three-start authority does not reset.

**Model-role question and answer:** options, in order: "Switch main and delegated workflow models
(Recommended)"; "Switch main session only"; "I need more details". Default: "Switch main and
delegated workflow models (Recommended)". The operator selected "Switch main and delegated
workflow models (Recommended)".

**Selected role scope, pending scoped confirmation:** each arm selects its model for the main
session, delegated work and internal reviews. Keep separate benchmark grading fixed. Hold
non-model per-role settings fixed between arms; do not infer delegated inheritance.

**Concrete routing conflict:** the existing App CI dispatch guidance fixes
workers to `auto` / `hydrafusion` (`plugins/continue-implementation/skills/ci/assets/app-coordinator.md`,
local worker dispatch), and `ARCH-Direct-Workflow` describes that fixed request. Installed CIP/CR
task aliases separately retain `gpt-6.1-sol`. Choosing the parent's model alone cannot satisfy the
selected whole-workflow comparison. Should the scoped revision include the minimum benchmark-only
routing support needed to select all measured roles explicitly, while preserving ordinary routing,
or retain a blocked live pilot until such support exists? Owner: this `/cip` scope gate, affecting
DEC-2, DEC-8 and REQ-1/REQ-3/REQ-7.

**Routing-scope answer:** options, in order: "Include benchmark-only routing support
(Recommended)"; "Keep live runs gated on routing support"; "I need more details".
Default: "Include benchmark-only routing support (Recommended)".
The operator selected "Include benchmark-only routing support (Recommended)".
Draft the smallest explicit, run-scoped override through existing routing owners. Normal routing,
global bindings and non-benchmark consumers stay unchanged. Both model arms use the same
benchmark-enabled skill revision. This selection permits drafting that scope, not implementation
or dispatch before final planning confirmation and subsequent execution authorization.

**Final operator answer:** "Confirm revised plan (Recommended)".
**Disposition:** resolved by the scoped confirmation recorded in `assets/intent.md`, effective
through DEC-1/DEC-2/DEC-3/DEC-7/DEC-8/DEC-9 and REQ-1/REQ-3/REQ-6/REQ-7/REQ-8/REQ-9 at the new
script-owned confirmation baseline. This recap remains advisory, not dispatch authority.
The existing quality rule,
upfront answers, three-start limit, manual budget monitoring and real human approvals are not
reopened by this recap. Repository sandbox settings remain unchanged. No implementation,
checklist advancement, model-binding change or paid run follows from this capture.

## 2026-12-12 - Host and existing default App

**Source:** direct operator in this original planning conversation.

> we do not have many options here, we will have to run it in the host and we will have to use the default install of the copilot app.

**Final operator answer:** "Confirm host-App revision (Recommended)".
**Disposition:** resolved by scoped confirmation in `assets/intent.md` and DEC-11.
This supersedes the recent isolated-App-route selection, not the pinned project-resource route.
Affected: REQ-1/REQ-2/REQ-7, DEC-8/DEC-10/new DEC-11, RISK-6/new RISK-14 and remaining steps.
Confirmed changed promise: no enforced write/credential containment; operator-managed host
precautions and explicitly acknowledged risk, with evaluator inputs withheld by procedure only.
Existing source/role qualification, frozen experiment and separate probe/trial authority remain.
Nine completed steps are retained; the new committed criteria baseline admits eligible offline
step 4.3. Live admission and separate probe/trial authority remain pending. This recap is advisory;
the protected criteria and script-owned confirmation marker bind the agreement.

## 2026-12-12 - Version-specific instruction canaries

**Source:** direct operator answer in this f98613 planning follow-up.

> good, do that

**Context:** the operator asked whether a skill or agent could receive a specific instruction that
would prove the correct version. The proposed response was to add version-specific behavioral
canaries, paired with pinned projection hashes and actual projected-helper execution, while
explicitly limiting what those signals prove.

**Selected direction, pending scoped confirmation:** add distinct canaries to the five projected
skills and three projected agent instructions. Keep expected values out of canary prompts; validate
each response against the exact pinned source, separately verify helper path/hash execution, and
never represent a canary as `ObservedOrigin`. Add a benchmark-only typed canary-evidence path and
offline tests before the live gate; move the human gate from 5.1 to 6.1.

**Interpretation and limit:** a matching marker is behavioral evidence that expected instruction
content was available to the responding context. It is not cryptographic attestation and cannot
prove exclusive project loading, absence of installed fallback/mixed instructions, effective model
routing or filesystem isolation. Known mismatches/fallbacks block; unknown exclusivity remains
unknown. Canary turns are setup usage, not trial starts, and count toward the monitored target.

**Disposition:** drafting only, pending the mandatory pre-confirmation review and operator
reconfirmation. No plan checklist progress, implementation, additional probe or trial is authorized.

## 2026-12-12 - Pre-confirmation review dispositions

**Source:** direct operator answer in the original f98613 planning conversation, following the
completed design review and applicability pass.

**Operator's exact selections:**

- "Apply all recommended corrections"
- "Five selected skills: CI, CIP, autopilot, CR, DR"
- "Fallback-only when true origin evidence is unavailable"

**Proposed interpretation:** revise DEC-12 and dependent plan criteria to preserve true-origin
evidence when available; otherwise require a fresh, context-bound canary in the same App context
that performs the benchmark work. Keep CEP and review-pr in the projected dependency closure only,
not as benchmark entrypoints under this scope. Rotate markers on relevant instruction changes,
verify actual execution of every operation-required helper separately, and make retained comparison
report missing/incompatible/legacy coverage as incomplete for controlled non-regression claims.
Document journal/resume propagation, role-call ceilings, existing non-trial accounting fields and
the skill-size cap. Correct the stale present-tense 5bcf79 ownership statement; its inspected plan
is archived as abandoned. Keep shared runner/accounting work out, with no new general schema or
authority store. Preserve the accepted host-access and evaluator-withholding limitations.

**Disposition:** these selections authorize only the proposed draft edits. They do not confirm the
revised criteria or advance the planning marker/checklist; final `/cip` confirmation remains
pending. No commit, implementation, setup probe, model request or paid trial is authorized.
The completed advisory review and applicability findings were presented in the conversation; no
review report was persisted. The selected-scope edits must remain distinct from that advisory record.

## 2026-12-12 - Default installed identity for local `/ci` workers

**Source:** direct operator follow-up in this f98613 conversation.

> we do not have many options here, we will have to run it in the host and we will have to use the default install of the copilot app.

> then update the baseline criteria

**Question:** should the mismatch exception apply only to `/ci` implementation workers, or also to
measured benchmark arms?

**Answer:** "Allow mismatch for /ci workers only".

**Proposed interpretation:** use the current publisher source's existing local-App identity path to
record the default App's ordered installed companion set declared for the worker and payload digest,
including manifests, even when it differs from publisher worktree bytes. The fingerprint does not
prove which copy the App loaded. This applies to `/ci` implementation workers executing plan steps,
not measured benchmark participants or canary contexts. Keep this identity separate from benchmark
source evidence; preserve the measured arms' exact project-projection, origin/canary and
helper-execution requirements. Do not update installed plugins or settings.

**Disposition:** proposed criteria update to DEC-13, REQ-12 and RISK-17, pending scoped confirmation.
The answer does not advance checklist progress, install/update plugins, authorize a live probe or
authorize benchmark trials.

## 2026-12-12 - Pre-confirmation review edit selection

**Source:** direct operator selection in the owning `/cip` planning conversation.

**Selected edits:** F1 - fix the canary-only bootstrap sequence; F2 - apply the fallback-only
canary rule to adaptation retests; F3 - mark 5bcf79 ownership as historical/abandoned.

**Disposition:** these selections authorize the corresponding current-plan draft edits only. They
do not confirm the revised criteria, advance the planning marker/checklist, or authorize
implementation, probes, model requests or trials. The original review findings and caveats remain
in the conversation; no separate review report is persisted.

## 2026-12-12 - Final scoped confirmation

**Source:** direct operator response in the owning `/cip` planning conversation.

**Exact answer:** "Confirm revised plan and commit".

**Disposition:** DEC-12 and DEC-13, including the selected F1/F2/F3 corrections, are confirmed.
The owner is authorized to write the planning-confirmed marker and commit the revised baseline,
then resume eligible `/ci` plan-step implementation after recording worker runtime identity.
This confirmation does not authorize live probes/canary requests, benchmark trials, installed
plugin or settings changes, model-binding changes, publication or deployment.
