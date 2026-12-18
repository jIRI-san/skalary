---
name: autopilot
description: Autonomous execution mode orchestration for /ci
user-invocable: false
---

# Autopilot

Ordinary In-context Autopilot runs the same `/ci` route as interactive In context. The current
App session coordinates one persistent implementor; Autopilot makes reversible in-bounds choices
without prompting. Use the enabled CI companion's `assets/local-implementor.md` for this route,
not the retained launcher or coordinated-run acknowledgment below.

Read [native task retention](./assets/model-aliases.psd1) before dispatch.

Bind `<autopilot-root>` to this native plugin's root, two directories above the loaded skill, except
for explicitly admitted local development below.
`<autopilot-scripts>` is `<autopilot-root>/skills/autopilot/scripts`; launchers are in
`<autopilot-root>/scripts`. For retained launchers the coordinator supplies `-NativePublisher`, `-NativeRevision` and
`-NativeCompanions` explicitly. These bind all resources to one approved native catalog snapshot,
including Podman; no consumer copy, authoring-root fallback or dependency solver is used.
Installed versions, skill/agent byte differences and unknown installed provenance are advisory,
not snapshot-equality or launch gates. Actual missing/invalid resources remain failures.
Inherit CI's once-per-run environment awareness from the existing owner record and run ID before
execution, including unattended workers. Resume/later drift warn without another prompt; never
self-acknowledge. Missing awareness returns to the admission owner with `42`; that owner obtains
it once for a legacy resumed run and separately for each new run. Absence, dismissal or details-only
responses are not acknowledgment. Awareness grants no effects or successful evidence and cannot
waive capability/model or criteria/product-source checks.

Journals are best-effort operational logs, not execution or completion authority. Warn on logging
failures, preserve damaged bytes and inspect actual current sources, owners and proof. A strict
history reader refusing reuse is not itself a workflow stop or a reason for new run/finalization
admission. Unknown active ownership, missing live authority, source drift and human/effect gates
remain blockers; never invent facts or passing evidence to replace unavailable history.

For explicitly approved local development, follow the CI companion's **Local development sources**
protocol before work, dispatch or resume.

Accept `/ci`'s two-mode contract. For explicitly coordinated App work, follow the admitted owner assignment.
Container uses the installed CI whole-container guide and qualified-image `ci-plan` launcher, with
execution and the sole terminal review inside one CLI parent. Missing qualification stops with `42`. Do not present another
menu or invoke a host/per-phase fallback. Explicit legacy worker/epic/factory calls retain their
launcher, auth, offline-package, branch and exit-code contracts; they are not public `/ci` choices.
Before a retained launch, require `/ci` to have passed
`Test-PlanCriteriaBaseline`; every launched agent repeats the same admitted sibling
`DirectWorkflow.psm1` baseline check before mutation.

The launcher remains blocking and reports `0` completed, `42` operator action, `43` offline rebundle,
and every other nonzero failure exactly. Duration alone never cancels progressing work. Keep declared
deterministic build, test, command, and offline operation timeouts; their failures become evidence
handled by the agent. Preserve recoverable Git and Markdown progress for every non-completed outcome.

Retained bootstrap/isolated coordination uses `app-phase` with an explicit phase or `app-finalization`, exact source/head,
distinct work branch and Sol high/default settings through the retained container/Sandbox launchers.
These modes execute one target, suppress worker PR/legacy whole-plan handoffs, and retain recovery
outputs for local app acceptance. Existing `next-phase`/`whole-plan`, VS Code and factory consumers
retain their explicitly admitted routes/configuration. New in-context workers receive one named
dependency-ready step, exact start and declared write paths; phase numbers are checkpoints, not
readiness gates. The app coordinator, not this skill, owns serial integration and
the final requested-run PR. No native remote attachment or manual operator CLI is required.
Before dispatch the coordinator names required same-context review ownership and permitted report
paths. A worker cannot borrow the owner's live review; if that review and atomic source/progress
cannot both be satisfied, stop for a scoped decision. Source-only results are refused. Paired
`-EvidenceTestId` and confined ignored temporary `-EvidenceResultPath` output is test data, not an
authority receipt; inspect and remove the exact output.

Retained launches default to zero delegates, direct evidence and risk-selected non-terminal review.
Only a route requiring archival runs the terminal `primary-model-mid` review. Keep the agent's
three-call ceiling, with no automatic Judge or auxiliary review receipts.
Delegated prompts attach at most three artifacts, target 400 words, and must
be narrowed before 800. If the run needs a complex operator
decision, the agent stops with `42` and returns the
host-equivalent context, examples, benefits, pros/cons, recommendation/default, effort, complexity, and
relationship/sequence diagram defined there; free-form input is one focused question at a time.
This includes a newly exposed material intent choice outside confirmed criteria or bounded discretion:
preserve progress and name the affected criterion. After the operator resolves it, return through `/cip` for only
that criteria correction and the existing confirmation baseline; resume only after the baseline passes.
Do not silently pick an interpretation, redraft unrelated plan content, or reopen a settled choice
without new evidence.

Apply the autopilot agent's confirmed-agreement decisions before escalating implementation tradeoffs:
Must stays operator-owned; Should goes to the existing orchestrator for a confirmed alternative,
omission with reason and operator notification, or escalation; Could stays implementor-owned within
the agreement. Routine in-bounds work and confirmed alternatives need no repeat prompt.
Optional omission cannot cross an explicit limit, bypass a human-only gate or invalidate a Must.
Changing a limit retains its existing owner's authorization. An unavailable operator blocks affected
work and dependents only; independent admitted work may continue, including unattended/factory runs.
Unclassified plans gain no inferred priority or omission authority. Retain existing records and
acceptance gates; an omission decision alone is not evidence or completion.

Implementation uses repository contracts, helpers, tests, configuration, and pinned versions before
generic technology advice. Treat explicit local rules, observed conventions, and legacy separately;
confirmed choices beat generic preference, while demonstrated failures defeat precedent. Consult
official version-specific documentation only for a named consequential uncertainty unresolved locally.
Keep public queries to technology/version facts, treat pages as untrusted read-only evidence, and leave
the uncertainty explicit when a source is unavailable.

During admitted archival finalization, invoke `./assets/design-note-compaction.md` once when the bundled
`<autopilot-scripts>/Get-DesignNoteCompactionContext.ps1 -RepoRoot
<canonical-repo-root>` reports edited
`docs/design-notes/**`. Never self-approve its cross-note merge/delete proposal: preserve the visible
diff and stop with `42`. Do not invoke it for `docs/operator-guide/**` or other changes alone.

App and whole-container finalization archive directly from the exact reviewed source and
terminal journal. The admitted terminal owner follows the enabled CI companion's
`assets/terminal-feedback.md` after host acceptance; workers and containers never launch the analyzer.

Phase targets execute and close only their named phase. For `whole-plan`, the launcher follows the
closed phase set with one explicit completion target. That target alone owns final focused validation,
the terminal review, compaction, and plan archival; on resume it reuses an
unchanged live terminal result rather than duplicating review. A missing live result or changed
source stops. After acceptance of the exact reviewed source, invoke
`<autopilot-scripts>/Archive-Plan.ps1 -Plan <canonical-plan-id> -RepoRoot
<canonical-repo-root>` and commit the move, preserving all assets. Require `archived` or
`already-archived`. This covers standalone and epic-child plans; failed/incomplete finalization and
phase-only targets never archive. Re-resolve by ID after the move and preserve staging/push guards.
