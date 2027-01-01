# Coordinated and retained CI routes

Use only the section selected by the run. Ordinary local App work does not use this guide.

## Run environment awareness for coordinated and retained routes

Before execution, report known/unavailable environment observations and obtain explicit awareness
once per run, subject to the native local archival retry exception below.
Offer **Acknowledge and proceed (Recommended)**, **Stop**, and **I need more details**.
Explain that acknowledgment accepts warning-only tracking, not compatibility, passing evidence or
publication/effect permission. Details explain the same choice and re-offer it; absence, dismissal,
ambiguity and mixed details/selection responses leave awareness admission pending, never demand
a version match. Stop preserves work and cancels this admission.

Reuse the existing owner record for the same run ID and owner: coordinated local App uses its
`assets/unattended-decissions.md` admission entry; issue/container owners use their existing journal.
For those journal owners, after opening/resuming the declared journal call admitted
`Confirm-CiRuntimeAwareness -Journal <journal>`; if missing, pass only the actual unambiguous
operator label via `-Response 'Acknowledge and proceed (Recommended)'`. Require `Status: ready`
before dispatch/execution in these routes, not before read-only inspection or journal declaration. This helper
appends one ordinary decision event, never rewrites the header. Do not copy App awareness into a
second journal record. Retained routes without a journal use their existing run capture/handoff.
The owner retains run ID, owner, actual answer and its advisory-only meaning, not a new ledger.

Resume and later drift only warn when that run already has awareness. Legacy resumed runs obtain
missing awareness once at admission; a new run needs new awareness except for a proved retry of the
same [bounded native local App archive effort](./app-coordinator.md#bounded-native-local-archive-sign-off).
That admission returns `InheritedAwarenessRef` only for the same original explicit authorization
and unchanged advisories. Carry that reference separately from the new `RunId` to the native
finalizer. Missing proof/reference or changed advisories use the existing owner gate, not a fabricated
same-run record. Unattended admission obtains awareness before execution; other workers inherit the
owner's same-run record and never prompt or self-acknowledge.
Missing inherited awareness returns to the owner with `42`, not a plugin-equality check. Archived
history remains read-only and never asks for execution admission. Actual missing resources,
capability/model rejection, criteria/product-source and journal integrity checks remain enforced.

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
Every CI run attempts an owner journal as an operational log, not an authority or admission gate.
App choices validate protected requirement/step mappings, including
already-checked human steps, not only AI slice declarations. They cannot check or omit a human gate.

Before closing shared work, verify every mapped requirement with `Get-CiRequirementCompletion`
and current test/file/live-review inputs. Its `Evidence` retains every failed/missing marker;
`Requirements[].RequiredEvidence` names the selected branch's obligations, not a waiver.
Never pass the raw all-markers verdict off as branch completion or skip a selected branch's proof.
Pass current `-Disposition` choices and evidence inputs to `Get-CiReadySlice` and
`Archive-Plan.ps1` for branched plans; `-Journal` is optional historical input. Explicit current
choices take precedence over history. An unreadable or mismatched journal warns, never supplies
passing proof and does not block a current evidence-backed choice. Omitted prerequisites do not release functional dependents;
only a proved confirmed functional alternative can do so. Exact-source slice acceptance, any review required by the admitted route or criteria, and human
gates remain mandatory. Resume rereads decisions and verifies current proof; history alone cannot
complete work. Unclassified/unlabelled plans gain no omission authority.
Journal-free or damaged-log runs need current facts, not log repair or a new finalization admission.
Keep current source/ownership, immutable criteria, required proof, human and external-effect gates.
Strict journal readers protect historical bytes; a refusal to reuse history is not a workflow refusal.
Do not fabricate events or call missing proof passed.

## Retained host and epic launches

Legacy host/epic/factory/repair calls retain launchers and configured effort/context, not public modes.
Native VS Code phase coordination stays deferred; Sol alias policy applies.

When installed `Get-PlanState.ps1` returns `Kind: epic` **on the retained non-app route**, take the hard host-only route:

```powershell
$epicScripts = Join-Path <autopilot-root> 'skills/autopilot/scripts'
& (Join-Path $epicScripts 'Invoke-EpicAutopilot.ps1') -Epic <state.EpicId> `
    -Target HEAD -RepoRoot <canonical-repo-root> -AutopilotRoot <autopilot-root> `
    -NativePublisher <explicit-publisher-git-root> -NativeRevision <approved-full-sha> `
    -NativeCompanions <comma-separated-declared-plugin-set>
```

Use canonical `EpicId` and state-resolution root, with literal local `HEAD`. Do not pick a child yourself,
select `NextChild`, or fall through to ordinary plan handling. The host-only wrapper refuses
`AUTOPILOT_CONTAINER=true`. Block and preserve exact exit status and outcome. On terminal success,
refresh the child mirror and use installed `Archive-Epic.ps1` to move the completed index to
`docs/implementation-plans/archived/epics/`. Archived epics remain resolvable history; never relaunch.

## Admitted archival finalization

During admitted archival finalization, follow the route's rules for
`<autopilot-root>/skills/autopilot/assets/design-note-compaction.md` when
`Get-DesignNoteCompactionContext.ps1` reports edited `docs/design-notes/**`.
For coordinated App and whole-container finalization, follow the coordinator guides' source-integrity lifecycle and
[terminal advice](./terminal-feedback.md). Preserve opt-in on resume; use admitted
`<ci-root>/scripts/TerminalFeedback.psm1`, from the admitted source.
Native local App checks the original authorization and observed starts before any terminal review
dispatch. Its one automatic retry after verified in-scope repair does not change current live review
or effect permissions. Follow the [local admission path](./app-coordinator.md#bounded-native-local-archive-sign-off).
For retained non-app completion, commit approved source before final evidence and the sole terminal review.
Archive only exact reviewed source; stop on drift or lost live result. After successful archival finalization, run installed
`<ci-root>/scripts/Archive-Plan.ps1 -Plan <canonical-plan-id> -RepoRoot <canonical-repo-root>`.
Require `archived` or `already-archived`; commit the plan directory move with all assets. Applies to
standalone and epic-child plans. Step/phase targets never archive; incomplete review, failed evidence or
operator stop blocks archival. Re-resolve by ID after moving; archives are history, not execution targets.
Preserve staging/push guards.
