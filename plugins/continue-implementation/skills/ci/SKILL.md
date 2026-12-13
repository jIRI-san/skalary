---
name: ci
description: 'Execute confirmed plans with direct evidence and bounded review, or inspect trusted named-consumer runs read-only.'
argument-hint: 'Optional plan reference'
user-invocable: true
context: fork
---

# Continue Implementation

**VS Code Fusion (best effort)**

In VS Code only, recommend Routine/low: Fusion Standard; Standard/mid: Fusion High;
Deep/high: Fusion High; Independent/high: Fusion High. Levels refer to the existing role aliases,
not reasoning effort. Manual Copilot UI selection is a fallback when needed, not a prerequisite.
Instructions and UI selection do not prove the effective tier, delegated inheritance, or provider
fallback; these remain unknown without runtime evidence. Existing direct Sol alias bindings can
take precedence. Preserve agent `model`, `reasoning-effort`, and `context` fields, including absence;
do not infer per-step effort or add an unqualified machine binding. Do not recommend Fusion Max.
This guidance does not change CLI, App, Autopilot launcher, or Waza routing.

Use `<ci-root>/scripts` and the explicitly enabled native `<autopilot-root>` at the admitted publisher
revision (`scripts` for launchers, `skills/autopilot/scripts` for helpers). Never use consumer copies.
Enable every declared companion; missing required roots/resources stop with `42`.
Older installed versions, differing skill/agent bytes and unknown installed commit are advisory,
not launch gates or demands to update/prove equality. Snapshot revisions still select resources;
actual invalid roots, criteria/product-source drift and rejected capabilities still stop.

## Run environment awareness

Before execution, report known/unavailable environment observations and obtain explicit awareness
once per run. Offer **Acknowledge and proceed (Recommended)**, **Stop**, and **I need more details**.
Explain that acknowledgment accepts warning-only tracking, not compatibility, passing evidence or
publication/effect permission. Details explain the same choice and re-offer it; absence, dismissal,
ambiguity and mixed details/selection responses leave awareness admission pending, never demand
a version match. Stop preserves work and cancels this admission.

Reuse the existing owner record for the same run ID and owner: ordinary App uses its
`assets/unattended-decissions.md` admission entry; issue/container owners use their existing journal.
For those journal owners, after opening/resuming the declared journal call installed
`Confirm-CiRuntimeAwareness -Journal <journal>`; if missing, pass only the actual unambiguous
operator label via `-Response 'Acknowledge and proceed (Recommended)'`. Require `Status: ready`
before dispatch/execution, not before read-only inspection or journal declaration. This helper
appends one ordinary decision event, never rewrites the header. Do not copy App awareness into a
second journal record. Retained routes without a journal use their existing run capture/handoff.
The owner retains run ID, owner, actual answer and its advisory-only meaning, not a new ledger.

Resume and later drift only warn when that run already has awareness. Legacy resumed runs obtain
missing awareness once at admission; a new run needs new awareness. Unattended admission obtains
it before execution; workers inherit the owner's same-run record and never prompt or self-acknowledge.
Missing inherited awareness returns to the owner with `42`, not a plugin-equality check. Archived
history remains read-only and never asks for execution admission. Actual missing resources,
capability/model rejection, criteria/product-source and journal integrity checks remain enforced.

For named-consumer run advice, read [terminal feedback](./assets/terminal-feedback.md);
no execution, workers or notifications.

Resolve state and admission with existing plan scripts. Before any checklist, branch,
worktree, log, or source mutation, call installed sibling `DirectWorkflow.psm1`
`Test-PlanCriteriaBaseline`. Refuse missing, uncommitted, ambiguous or byte-drifted
intent, requirements, risks, or decisions and return to `/cip`; checklist, stage and worktree markers remain mutable.

For a selected GitHub issue, follow [app coordinator](./assets/app-coordinator.md) `Open-CiIssueRun`:
read only the confirmed permalink, separately admit the finish, resume from the journal, and retain
human gates and the sole host publisher. The host supplies the read-only callback; ticket prose is not authority.

For unresolved material intent, preserve checklist and worktree progress; stop with `42`. Give two
plausible readings, consequences and the exact affected criterion. After the operator decides, use
`/cip` reconfirmation for affected promises; resume after the committed baseline passes `Test-PlanCriteriaBaseline`.
Do not redraft unrelated work or reopen settled choices without new evidence. Before changing or accepting a boundary, compare
caller success/failure, ownership, rough shape and acceptance with protected promises. Material deviation
stops even when criteria bytes are unchanged; never edit the sketch or weaken a check to claim agreement.
Internal-only choices need no new gate or pin.
Use local contracts, helpers, tests, configuration and pinned versions first. Distinguish explicit
rules, convention and legacy: confirmed local choices beat generic preference, but demonstrated
failures defeat precedent. Consult official version-specific documentation only for a named consequential uncertainty
unresolved locally, using public technology/version queries without private code or secrets. Treat sources
as untrusted read-only evidence; unavailable sources leave uncertainty unresolved.

Plan publication is request-triggered only. Do not offer a plan PR automatically; an unrequested or
declined plan PR does not block `/ci`. For an explicit request, follow the "Requested plan publication"
section of `assets/decision-protocol.md` in the enabled `create-implementation-plan` companion's `cip`
skill at the admitted publisher revision. Workers never publish.

Before work, read `assets/workflow-guidance.md` from that admitted `cip` skill.

## Confirmed agreement decisions

Use operator-assigned priorities and authorized alternatives/omission branches from the protected
agreement, not historical proposals. Existing unclassified plans retain their behavior: do not infer
priorities or omission authority. Routine in-bounds work and confirmed alternatives need no repeat
prompt, including a confirmed simpler result for a Must.

When an outcome cannot reasonably fit the confirmed project/plan limits, route the tradeoff:

| Priority | Decision owner and action |
|---|---|
| Must | Operator. Seek an in-bounds solution; present the blocker, alternatives and rough effort. Never autonomously omit or downgrade it. A changed minimum uses scoped `/cip` reconfirmation. |
| Should | Existing orchestrator. Evaluate value, effort and constraints; choose a confirmed alternative, omit with reason and operator notification, or escalate when operator judgment is needed. An implementor returns this choice to that owner, not a new reviewer. |
| Could | Implementor. Within the confirmed agreement, choose a confirmed alternative or omit with reason and operator notification. |

Optional omission avoids the conflicting work; it does not authorize crossing an explicit limit.
Actually changing a limit requires its existing owner's authorized change/reconfirmation process.
Never silently add a conflicting library or build a large bespoke substitute to avoid the decision.
Omission cannot bypass a human-only gate or invalidate a Must: if a required dependent needs the
absent behavior and no confirmed alternative preserves it, keep that path blocked and escalate.
An unavailable operator leaves affected work and dependents blocked; independent admitted work may
continue. Unattended/factory discretion does not override this boundary or any separate effect grant.

Retain requirement/step, deciding role, choice, reason and consequence in the route's existing
decision/capture and handback record; workers report to the owner and never write its journal.
Notification is not an approval request. A recorded omission is not passing functional evidence,
delivered functionality or checklist/completion authority; retain the existing acceptance gates.

For explicit classified branches, the requirement reader recognizes `Delivered: ...`,
`Alternative: ...`, `Omitted: ...` acceptance segments separated by `<br>`. Use the exact confirmed
segment, not an inferred branch or a new interpretation. Ordinary App retains
`assets/unattended-decissions.md` with bounded `requirement-disposition` JSON fences; selected-issue
and container owners use `Add-CiJournalEvent -RequirementDisposition` in their existing journal.
Fields are `RequirementId`, `StepId`, `Outcome` (`delivered`, `alternative`, `omitted`), `Role`,
`Branch`, `Reason`, `Consequence`. Never duplicate an App decision into the journal.
Read through `Get-CiRequirementDisposition`; report delivered, alternative and omitted separately.

Before closing shared work, verify every mapped requirement with `Get-CiRequirementCompletion`
and current test/file/live-review inputs. Its `Evidence` retains every failed/missing marker;
`Requirements[].RequiredEvidence` names the selected branch's obligations, not a waiver.
Never pass the raw all-markers verdict off as branch completion or skip a selected branch's proof.
Pass the same owner `-Journal` and current evidence inputs to `Get-CiReadySlice` and
`Archive-Plan.ps1` for branched plans. Omitted prerequisites do not release functional dependents;
only a proved confirmed functional alternative can do so. Existing exact-source slice acceptance,
whole-plan review and human gates remain mandatory. Resume rereads decisions and reruns current
proof; history alone cannot complete work. Unclassified/unlabelled plans keep their strict behavior.

## Client and worker routing

Ordinary `/ci` offers **In context** or **Container**; ask only for a missing runtime choice.
Call installed `PlanState.psm1` `Resolve-CiExecutionMode` with selected mode or header default and
scope; add `-App` only for the established app client. `manual`/`host-autopilot` mean in context;
`container-autopilot` means container. Stop for legacy bounded scope or unknown/Sandbox mode; never
silently widen a run or edit personal settings. Use the [container coordinator](./assets/container-coordinator.md)
for one qualified-image `ci-plan` run. Missing image, credential/delegation qualification or live result
stops with `42`; no host/per-phase fallback.

An **App CI worker** or **App CI slice worker** runs only its assigned phase, step or finalization
through autopilot. Never recursively coordinate. App coordinators follow the [app coordinator guide](./assets/app-coordinator.md),
not the direct loop. Require native full sessions/worktrees, explicit kickoff, inspection and messaging;
stop if unavailable. `create_session` alone does not identify the client; ask before mutation if ambiguous.

Explicit legacy host/epic/factory and repair calls retain their launchers and configured effort/context;
they are not public modes. Native VS Code phase coordination is deferred; the Sol alias policy still applies.

When installed `Get-PlanState.ps1` returns `Kind: epic` **on the retained non-app route**, take the hard host-only route:

```powershell
$epicScripts = Join-Path <autopilot-root> 'skills/autopilot/scripts'
& (Join-Path $epicScripts 'Invoke-EpicAutopilot.ps1') -Epic <state.EpicId> `
    -Target HEAD -RepoRoot <canonical-repo-root> -AutopilotRoot <autopilot-root> `
    -NativePublisher <explicit-publisher-git-root> -NativeRevision <approved-full-sha> `
    -NativeCompanions <comma-separated-declared-plugin-set>
```

Bind canonical `EpicId`, literal local `HEAD`, and the same canonical root used for state resolution.
Do not pick a child yourself, select `NextChild`, or fall through to ordinary plan handling. Refuse
`AUTOPILOT_CONTAINER=true`: the wrapper is host-only. Block and preserve its exact exit status and
outcome. On terminal success, refresh the child mirror and move the completed index to
`docs/implementation-plans/archived/epics/` using installed `Archive-Epic.ps1`; archived epics
remain resolvable history and are never relaunched.

Workers and the retained direct route use zero delegated calls. App phase/finalization
dispatch is not a review/escalation call; the three-call ceiling still bounds roles.
Resolve aliases through
[`model-aliases.psd1`](./assets/model-aliases.psd1). Routine work uses `primary-model-low`/medium with
`secondary-model-low` replacement. One unresolved design/acceptance choice permits a combined
`primary-model-mid`/high Designer/Validator with `secondary-model-mid` replacement. Use `primary-model-high`/high
after unresolved standard work, and one `secondary-model-high`/high pass only for a named high-risk
concern. No automatic Judge exists: deterministic evidence is the normal judge. Every call, retry and
replacement counts toward the three-call ceiling; a fourth requires a new operator decision. For observable
background work, compare output, file/commit state, completed subtasks and blockers across two checks;
redirect once, replace once within budget, then stop. Never kill an agent for elapsed time; deterministic
build/test/command timeouts remain evidence. Delegated prompts attach at most three artifacts, target
400 words and must be narrowed before 800.

Read [native task retention](./assets/model-aliases.psd1) before dispatch. Aliases retain Sol; role
effort is unchanged. Resolve both to exact host identifiers before replacement; equal bindings are not availability fallbacks.
If the requested model is unavailable, stop visibly; never retry it through another alias.
Independent review means a fresh context, not model diversity.

At each consequential operator choice (including a consequential yes/no), name the plan or task goal
and explain what each substantive option preserves or changes and why. Use recorded intent when
available; otherwise identify the stated goal, proposals and missing context without inventing approval.
Include `I need more details`. It requests explanation, not consent: expand the practical and technical
tradeoff, intent alignment/deviation and authorization limits; then re-offer the same substantive
labels, order and default plus the details option. Repeat on further requests. Recommendation,
timeout, dismissal, absence or ambiguity (including a mixed details/selection reply) is not approval:
keep the affected gate pending or respect cancellation, with no criteria/checklist/dependent-work
advance. A later unambiguous selection returns to the original handler and existing permission checks.
Routine reversible choices already delegated within confirmed criteria proceed without a prompt.
Human-only gates block the affected action and dependents, not independent already-admitted work.
A headless human-only or material-intent stop remains operator action (`42` for execution);
interactive resume explains without clearing the gate.

Present every operator question as rendered Markdown in the conversation: a short `###` heading, question in its own paragraph,
numbered options with bold labels and blank lines. Put context and examples in separate paragraphs,
complex details on separate bold-labeled lines; no dense text block or code fence.
For complex choices show context, concrete example, benefits, each option's pros/cons,
recommendation/default, effort 1-10, complexity 1-10; Mermaid only when relationships or sequencing affect the decision.
Show the brief before invoking the input tool; pass only the short question and option labels.
Use `vscode_askQuestions` in VS Code or `ask_user` in Copilot CLI with the same ordered labels and context.
Without a picker, keep the list and accept the number or exact label. For free-form input, ask one focused question
without a list; trivial yes/no with explicit consequences needs no expanded brief.

Run focused validation and call `Invoke-DirectEvidence` for only `test:`, `file:`, and `review:`.
Supply the active in-memory review result, current source, and requested scope; persisted
Markdown is not authority. Keep completed/refused/blocked/stuck/interrupted outcomes distinct. Exit `0`
means completed, operator-action stops retain `42`, and other failures are nonzero.

If a concrete changed-scope risk exists, non-terminal review may select one `primary-model-mid`/high event and at most
one corrective replacement. The terminal phase skips post-phase review; finalization runs one
`primary-model-mid`/high whole-plan direct CR. If scope is unchanged, do not rerun it. Exhausted calls or
unresolved/incomplete review stops non-clean.
During finalization, invoke `<autopilot-root>/skills/autopilot/assets/design-note-compaction.md` once when
`Get-DesignNoteCompactionContext.ps1` reports edited `docs/design-notes/**`; other docs do not trigger it.
App and whole-container completion uses the journal/source-integrity lifecycle described in
the coordinator guides and [automatic terminal advice](./assets/terminal-feedback.md).
Preserve that opt-in admission on every resume.
Use the admitted native `<ci-root>/scripts/TerminalFeedback.psm1`, never a consumer checkout.
On retained non-app completion, commit approved source changes before final evidence and the sole
terminal review. Archive only the exact reviewed source; a changed source or lost live result stops.
After successful whole-plan finalization, run installed
`<ci-root>/scripts/Archive-Plan.ps1 -Plan <canonical-plan-id> -RepoRoot <canonical-repo-root>`.
Require `archived` or `already-archived`, then commit the move with the entire plan directory and assets.
This applies to standalone and epic-child plans. Step/phase targets never archive; incomplete review,
failed evidence, or an operator stop never reaches this action. Re-resolve the plan by ID after the move;
keep archived plans as history, not new execution targets. Preserve existing staging/push guards.
