# Planning and execution canvas

Read-only snapshots in the native Copilot App package. Open with an explicitly authorized absolute
`root` and canonical `planId`. A plan alone selects no execution run.

The `show_execution` action receives one existing owner transfer, never an instruction to start
or resume work. Its `source` binds `kind` (`ordinary` or `issue`), `runId`, `writerId`,
`journalPath` and the exact `repositoryRoots` map. Ordinary input carries `ownerResult`:
`Records` from the owner's `Read-CiCoordinationJournal -ReadOnly`, `Accepted` from its checked
revision set or recovery result, `SourceCommit`, and `RequiresCurrentEvidenceAndScopeReview`.
The last field must explicitly be false for current checked integration presentation; recovered
results remain historical. Records alone, `Accepted=false`, attempts and checklist marks
cannot establish acceptance. These fields are transient presentation inputs, not saved authority.

Explicit issue selection calls the existing recorded `Get-CiIssueHandback` path with the selected
owner root, plan, run and repository roots. Its recovered acceptance is always historical.
No writer is opened, no historical run is discovered and no live review is reconstructed.

Optional observations carry the matching root, plan, run, writer, journal, source revision,
slice and session identities. The journal's latest dispatch must assign that session to that slice.
Only bounded status, activity and pending-input booleans are displayed; no transcript, question
text or answers are accepted by the action schema. Unmatched observations and unmapped blockers
remain explicitly unavailable. Recorded blockers and decisions are history, not current gates.
Issue decisions retain the existing bounded `UnattendedDecision` criterion, choice, assumption,
rationale, consequence and disposition as inert history; ordinary decision events retain their reason.

The provider retains presentation only in memory. Rehydrate starts from plan selection and drops
the transfer. The private refresh read invalidates transferred live activity and downgrades ordinary
acceptance to historical; re-reading disk cannot re-observe host status. Snapshot freshness remains
unverified. After `show_execution`, the caller focuses/reopens the same panel using the host canvas
tool to reload its loopback page; the action does not push into an already loaded iframe.
Manual refresh UI and Podman observation are separate, unfinished plan slices.

Deterministic fixtures exercise the packaged readers and loopback callbacks, not native installation,
App rendering or real worker/container observation. Human qualification remains separate.
