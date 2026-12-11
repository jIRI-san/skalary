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
Manual refresh UI remains a separate, unfinished plan slice.

For Podman, the owner may also supply `source.podmanTarget` with its already-known `engine`
(`podman`), explicit `connection` and full `containerId`, plus a separate `podmanObservation`.
The observation must match all three target fields and the exact root, plan, run, writer, journal
and source revision. Only a `live` observation with a supported state displays container state;
missing, mismatched, inaccessible, stale or terminal input leaves current state unavailable/unverified.
Archived/terminal runs suppress live state. Refresh without re-observation invalidates it, and
rehydrate drops the transfer. No container name, image ID/tag, attempt exit or checklist implies state
or progress. Only scoped display fields survive projection; no raw inspect data or inventory is shown.
These private transient fields transfer existing owner observations, not new journal/producer
authority. The canvas never runs Podman or discovers a connection or container.

Deterministic fixtures exercise the packaged readers and loopback callbacks, not native installation,
App rendering or real worker/container observation. Human qualification remains separate.
