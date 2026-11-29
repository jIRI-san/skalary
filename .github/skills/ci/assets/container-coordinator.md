# Whole-container owner

This route replaces host-only terminal review **only for `ci-plan`**. Retained app phase,
isolated lifecycle, epic and repair calls keep their contracts. Do not invoke `/ci` recursively.
The host supplies `/tmp/ci-run.json`: the original portable declaration, mapped repository roots,
exact native/image identity and blocking invocation ID. It supplies no publisher, deployment or
Git credentials. Siblings and consumer tests are mutually trusted, not sandboxed from each other.

Import installed `CiContainer.psm1`, `CiCoordination.psm1`, `CoordinationJournal.psm1` and
`DirectWorkflow.psm1` from `<ci-root>/scripts`. Repeat the criteria baseline before mutations.
Build the revision set through `New-CiRevisionSet` using the declared repos/slices/checks. On
restart use `-Resume` and the original bases, then `Resume-CiCoordinationJournal` with the mapped
roots and freshly collected identity. Reconcile outstanding assignments before dispatch; do not
reconstruct accepted results from conversation or duplicate a completed slice.

Open `Open-CiContainerRun` with the run/writer/identity/ordered scope. Commit its journal before
workers start. Read confirmed criteria and caller scenarios. `Get-CiReadySlice` selects disjoint
dependency-ready work across phases. Use native CLI task delegation in distinct Git worktrees
under `/tmp/ci-workers`, never app sessions or nested Docker. At most two implementation delegates
plus the sole terminal review (three calls including retries); default to direct parent work.
Each delegate receives exactly its declared ready slice, full current head, native tuple, paths,
checks and no integration, human, publication or finalization authority. Integrate serially with
`Test-CiSliceResult`/`Add-CiJournalIntegration`, revalidating current interfaces and combined
evidence. Direct parent work uses the same distinct slice worktree and acceptance helpers; never
manufacture accepted-slice records. A missing native delegation capability stops; a different host
is not a substitute.

Human gates stay unchecked. Independent ready work may progress around a gate; when no ready work
remains, record `needs-human` and return `42`. Missing offline packages return `43` without a
host rebundle execution or new image. Other failures retain their exact nonzero status. The shell
keeps Git bundles, dirty files, journal, session, exact usage and transcripts in the same retained
container. Never auto-stage recovery or push. A qualified resume restarts this container/session;
changed executable, native payload, image, base, scope or missing journal stops before redispatch.
Read-only `/feed` may be copied to an out-of-tree cache; never mutate the mount or run consumer
restore on the host. No phase relaunch or legacy completion handoff loop.

Copilot's process exit is not an agent verdict. For operator/denied-action stops write the existing
`.autopilot-halt`; for missing offline packages write `.autopilot-rebundle-needed`. These force
`42`/`43` even if the CLI exits zero. Remove a satisfied marker only after qualified resume admission.
The shell records stop refs through the same journal writer and keeps separate exact usage files
per invocation. Commit only admitted journal metadata before restart reconciliation; dirty product
work is still recovery work, never an automatically completed slice.

Once every step is complete, run conditional design-note compaction and current focused evidence
before selecting the clean completed **source set**. Run native `/cr` once, inside this parent
environment, over the original declared scope and every exact repository head. Preserve the live
object returned by `Write-DirectReviewReport -ResultOnly`; add the actually reviewed ordered
`Revisions` (`Repo`, `Commit`) to that object. Never recover a clean verdict from a Markdown report,
JSON file or transcript. Non-clean, missing or changed-source results stop, not rerun automatically.

Call `New-CiContainerReviewBinding -Run $run -ActiveReviewResult $liveReview -Verify $currentChecks`.
This checks current source evidence and appends the advisory review event. Keep its binding in the
same live parent context. The legacy learning writer remains until Phase 9: write learning referring
to the reviewed owner head and commit it **with the review journal event** immediately after source.
Then archive the plan in a separate commit. Journal/usage metadata are the only extra plan-asset
writes allowed after review; all other reviewed source/plan bytes remain unchanged.

With clean final heads, first call `Complete-CiContainerRun -Run $run -Binding $binding
-AttemptId $inputRun.AttemptId -Verify $currentChecks -ValidateOnly` (not completion transport).
After it passes, reopen the journal by canonical plan ID in its archive,
append the `terminal`/`success` event with exact source/archival commit and usage refs, and commit only
that journal metadata. Call the same completion helper without `-ValidateOnly` at this clean metadata
head. Serialize its returned object only to `/tmp/ci-result.json`, never Git. This adds no source change,
second review or reconstructed authority. A missing usage ref is explicitly unavailable; the
still-running parent's final CLI sidecar is retained by the shell.

The host consumes this live invocation's transport, checks exact run/identity/base/source/scope,
unchanged human authority and separate lifecycle commits, and does not execute consumer tests or
review again. Losing the binding after review is incomplete (`42`): preserve work, do not reconstruct
authority or repeat accepted effects. This trusted single-worker transport is not an adversarial
proof against a sibling forging a result.

## Host admission

Select container through `Resolve-CiExecutionMode`. Prepare an exact declaration with `RevisionSet`,
`RunId`, `WriterId`, `Scope`, `Identity` and `ImageNativeSourceRoot` (the original native-source
manifest root baked into the qualified image). The image is already built from the admitted native
revision; the launcher never resolves latest CLI, rebuilds or changes it on resume.

Supply a separately authorized, **observed effective-capability qualification**:
`Evidence = qualification:<id>`, exact `Identity`, SHA-256 of the injected credential,
`Copilot = true`, `Tools = true`, `Publisher = false`, `Deploy = false`, `GitCredentials = false`.
`Tools` is the operator's explicit in-container tool grant; it enables CLI `--allow-all-tools`,
not external publication or destructive-action approval.
Do not manufacture this from environment names, requested scopes or a successful Copilot login.
Qualify the credential's effective reach, the image's credential-free home, native task capability,
mounts and denied-action behavior at the live operator gate. Unknown or unsafe grants stop.

Call installed autopilot `scripts/launch.ps1 -PlanSlug <slug> -Mode ci-plan -Runtime container`
with the explicit native tuple and `-ContainerDeclaration`, `-ContainerCapabilities`,
`-ContainerToken`; `-ResumeContainer <retained-name>` resumes that exact qualified environment.
No ambient credential lookup or authenticated Git setup is used. Source travels in read-only Git
bundles, not a host checkout/cache/socket mount. Host-only returned Git inspection disables global
hooks/filters; it runs no consumer command. Failed acceptance retains the transport and container.
Live app/Docker qualification is deferred until 8.1a; fixtures establish development behavior only.
