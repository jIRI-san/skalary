# Intent

## Goal

Give plan authors and operators one Copilot App panel to see what they decided, what remains open,
and what the current run is doing, without moving workflow ownership into the panel.

## Desired outcome

In `/cip`, show captured intent, settled decisions, unresolved points, and the RFC and diagrams once
the planning workflow has written them. Return to open points or revisit a decision through existing
planning. In `/ci`, show phases and steps, child sessions and their assignments, running Podman
containers when observable, autonomous decisions, progress and blockers.

### Selected operator wording and confirmed interpretation

- Source/date: [Epic `210d10`](../../archived/epics/2026-12-05-210d10-skalary-workflow-follow-ups/epic.md),
  Goal and Decomposition notes; parent handoff, 2026-12-05.
- Selected operator wording recorded in the epic: “go through all the changes mentioned in the document and prepare a implemenatation plna for them”
- Approved epic interpretation for this child: plan a canvas view over planning/execution state;
  child 3 (`0ebae0 — planning-execution-workflow`) owns the state-source contract. Operator
  confirmed that contract through the parent against committed baseline
  `8f640c4a3a52be4ab9f5f22c48849bda488e4d5a`. This approves the interface prose, not implemented
  behavior or this plan's requirements. The view is not a second state store, approval mechanism or
  source of execution authority.
- **Child 3 DEC-6 / REQ-9 inherited as this plan's REQ-7:** Every generated human-facing plan
  reference shows its canonical six-character ID and readable slug. This is display text; machine
  IDs, arguments and dependency markers retain their existing formats. ID-only `/ci` input still
  works.
- Original criteria were confirmed on December 5 at
  `a133874acc7207242ebbbc04e5fc4645fd2a2754`. The saved prose still called them a draft;
  that wording did not invalidate the verified Git baseline.
- Current request, December 10, 2026: "we have a plan for planning and execution canvas. we want
  to look into it and see how well it fits into recent changes and make it ready for execution".
- Operator selected "Restore and refresh here (Recommended)". The eight original plan files were
  restored without product changes at `e40c365f451cda71a81b41d05c1954815ac74834`;
  the installed baseline checker verified that local confirmation commit before edits.
- Operator then selected "Keep the read-only local App scope (Recommended)".
  Confirmed interpretation: retain one native plugin canvas, existing planning/execution owners,
  manual refresh and explicit unavailable/stale observations; add executable slices, estimates and
  human App qualification. Preserve the archived epic as provenance rather than reopening it.
  This authorizes this scoped planning refresh, not implementation, plugin installation or publication.
- Current source comparison is against `a2499ea9679c6a2dfe46fbf16d13412fd5de64bf`.
  The prerequisite is integrated and archived; its read-source contract is now present in current
  implementation and documentation, not merely a sibling's proposed interface.
- Final operator answer, December 10, 2026: "Confirm revised plan (Recommended)".
  Disposition: confirmed the presented revised intent, REQ-1 through REQ-8, risks and decisions,
  including contextual RFC/capture, historical acceptance, bounded refresh and native local App
  qualification. Persist the script-owned marker and commit the new local baseline. Implementation,
  installation, publication, merge and deployment remain unauthorized by this planning confirmation.

## Proposed December 12 execution-dashboard follow-up

- **Selected operator wording, December 12, 2026:** "Step → assigned session → current status → latest activity → elapsed active time → needs attention → result"; "try top extract as much information as possible, especially used ai credits, if possible, for each session. we do not have to have real time information, but once a minute update would be good"; and "ok, so the autorefresh shoiuld be on by default, add picker with 1, 2, 5, 10 minutes in it".
- **Proposed interpretation, awaiting this visit's final confirmation:** Preserve both existing execution inputs: explicitly selected confined journal history, which is not current acceptance, and the transient known-owner result, which may display only its already owner-checked exact-source acceptance under DEC-7. Read the confined ordinary App decision log as separately labeled history and never assign it to a selected run without an exact identity binding. Reconcile a known-run journal with only its explicit session assignments and read-only current App/runtime observations. Show worker and parent checklist marks separately; show task activity and elapsed time only from APIs that report them. Use actual reported viewer-session/configured-agent credits when available; label unsupported separate worker/subagent credit attribution as unavailable, never estimate or double-count it. Auto-refresh starts enabled at one minute, offers one/two/five/ten-minute intervals and an off switch, and remains a bounded read-only snapshot rather than a live authority or new telemetry store.
- The package containing this behavior is `planning-execution-canvas` 1.0.6, published on `main`. This proposed record does not complete human App qualification 3.2, authorize installation or rollout, or change any other plan's authority. Existing DEC-5 and the current confirmed criteria remain effective until this scoped proposal is confirmed and its new Git baseline is verified.

- Current follow-up wording: "for the ui -- can canvas just read the context of current session and
  check for plans in docs/implementation-plans folder? or ask for where the plans are located via
  file picker?" The operator accepted the proposed fix with "ok, fix the issues". Confirmed scoped
  interpretation ("Confirm revised scope (Recommended)"): an input-free App open lists plans in the current
  worktree; the operator selects one. Explicit root-and-ID opens remain supported. No native file
  picker or arbitrary-folder discovery is included.

## Success signals

- A plan author can tell what is settled, what is unresolved, and where the existing conversation
  handles the decision; a draft RFC is not shown as approved.
- An operator can distinguish accepted progress, observed activity and unavailable observations,
  including whether a worker or container can be attributed to this run.
- Generated plan references remain actionable and unambiguous in every human-facing surface.

## Non-goals

- New approval, editing, orchestration, runner, run-history service or transcript crawler.
- Changes to the producer workflow owned by `0ebae0 — planning-execution-workflow`;
  no other sibling is a prerequisite. No reopening the archived epic or declaring its absent
  children complete.
- Remote, headless or VS Code canvas support; automatic session/run discovery; engine inventory;
  automatic opening in every `/cip` or `/ci` turn; new workflow state schemas or live-status services.
- Canvas code, prototypes, execution, workers, publication, pushes or merges in this planning turn.

### Delegated discretion and deferred choices

- Authorized now: reconcile and revise this child's assets, without updating the archived epic index.
- Parent-routed operator selection, 2026-12-05: apply the three pre-confirmation review
  corrections to this draft only. This authorizes draft edits, not final criteria confirmation or
  implementation.
- Local Windows Copilot App and native plugin distribution are selected for the refreshed plan.
  Renderer organization, private projection shapes and focused fixtures are delegated within the
  read-only promises. Existing absolute read-only/source-identity rules remain invariants because
  presentation has no delegated workflow authority; missing evidence is an explicit unavailable
  result, not an exception allowing inferred state.
- Native installation, App rendering/reconnect and live observation support require implementation
  evidence. The human App qualification step stays open until observed. If the normal plugin route
  cannot work, stop affected work for this conversation's scoped `/cip` decision; do not install a
  project/user/session fallback, widen host support or weaken acceptance.
- A known owner may supply existing read-only observations to the view. Their transfer is
  presentation input, not a new producer or proof of a later live observation. Unavailable worker
  or container observations do not block independently useful plan and journal views.

## Definition of done

- For this visit: reconcile the delivered source contract, complete the revised RFC/steps/criteria,
  run one pre-confirmation review for this changed draft, obtain final scoped confirmation, and
  commit and verify its Git baseline. The December 5 review is not rerun on unchanged scope.
- For later execution: implement REQ-1 through REQ-8, preserve workflow authority and unknown-state
  behavior, complete focused current proof and the human App qualification, and update the
  directly related design/operator documentation. No execution is started by planning confirmation.
