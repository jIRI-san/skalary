# Domain Model

## Terms and meanings

- **Plan and criteria identity:** workspace/root plus canonical plan ID selects the plan. Structural
  markers and checklist come from owner-parsed `Get-PlanProgress`; `Get-PlanMetadata` adds phase/step
  role and `After`. `Test-PlanCriteriaBaseline` verifies the baseline commit and marker. Displayed markers
  alone do not prove confirmation.
- **Planned/checklist progress:** plan metadata and checklist state. **Accepted progress:** only
  exact-source checked integration results in the known owner's run. These are distinct.
- **Run and assignment:** a run exists for this view only when supplied by a known owner record. A
  plan alone maps to no session/run. Child session status belongs to an assignment only when matched
  by owner/runtime observations.
- **Recorded decision:** a planning decision, existing `/ci` handback entry, or ordinary App
  decision-log entry. Ordinary App log entries are separately labeled history and have no run
  assignment unless an exact identity binding is present. **Live question:**
  an actually present open owner question or matched pending-input observation. Historical decisions
  are not current outstanding questions.
- **Activity:** matched current App/runtime observation; informs status, not acceptance or completion.
  **Terminal history:** owner-recorded run disposition; not a current activity observation.
- **Historical acceptance:** existing owner-verified source records recovered from a journal or
  archived run. They describe that source/run; they do not supply current proof or live authority.
- **Context versus protected criteria:** intent, requirements, risks and decisions are baseline-bound.
  RFC and Capture remain contextual prose; baseline success does not approve their current contents.
- **Container identity:** `DockerImageId` identifies an image. It is not a container ID or proof of
  a live container or status.
- **Panel instance:** App focus and renderer lifecycle handle, not a plan/run identifier.

## Actors and boundaries

- Plan author and run operator use the panel to read or return to the existing workflow.
- `/cip` owns intent, criteria, decision handling and confirmation. `/ci` and its coordinator own
  admission, reconciliation, progress and execution. The App/runtime and Podman can observe activity
  in their own scoped domains. The panel projects facts it is authorized to read.

## Interfaces and ownership

- Existing plan readers, confined assets including the ordinary App decision log, criteria-baseline
  checker, known owner journal/issue handback and matched live observations are the only proposed
  sources; see [DEC-5](decisions.md) and [the source contract](references.md#operator-confirmed-child-3-source-contract).
  The sources' exact scope and meaning stay with those owners.
- Return to the original live owner picker when available; otherwise ordinary `/cip` with plan and
  decision/criterion reference. The view supplies no answer/edit transport.
- The runtime routes canvas lifecycle calls; the App renders the provider's view. Renderer ready
  means the provider is connected, not that plan, worker or engine observations are current.
- An explicit owner-supplied observation is transient presentation input. Native agent tools are
  not assumed extension APIs; refresh invalidates observations it cannot re-observe.
- Archived `210d10 — skalary-workflow-follow-ups` remains provenance. The active canvas plan
  retains the delivered `0ebae0 — planning-execution-workflow` dependency and executes individually.

## Invariants

- The canvas owns presentation only. It cannot accept evidence, confirm a decision, change a
  checklist, start/resume work or reinterpret a pending human gate as approval.
- Missing, stale, inaccessible, mismatched and terminal records remain distinct as far as their
  authoritative sources establish; never turn unknown into idle, completed, failed or stopped.
- Every generated human-facing plan reference includes canonical six-character ID and readable
  slug. Machine IDs, arguments and dependency markers remain unchanged; ID-only `/ci` input remains
  accepted.
