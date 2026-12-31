# Approved design

## Outcome and proposed behavior

Resolve one explicitly named root-to-leaf hierarchy, reuse matching siblings, create missing
levels including the root, and perform the selected operation at the leaf (REQ-1/2/3).
The first slice is a working SaveDocument invocation for the three-level example, with
an unchanged original and attachment, not a standalone resolver library.

## Components and boundaries

- Extend Get-OrCreateWikiCaptureTopic / Find-WikiTopicChild / New-WikiTopic in
  plugins/personal-wiki/scripts/Invoke-PersonalWiki.ps1 into one small shared resolution
  path. These plugin-owned scripts are the current source.
- Wire SaveDocument and DocumentCapture.ps1, Capture, Move-WikiInboxNote, NewTopic,
  and manual meeting filing to the same rules. Keep content-specific validation
  and duplicate checks with their existing owners.
- Perform full-path validation and operation admission before creation. Keep local
  resolution/write coordination under the existing wiki writer discipline. Meetings
  already have a separate lock; inspect ordering and avoid opposite acquisition orders
  or a generic transaction/locking framework.
- No filesystem nesting, schema, external dependency, new UI, or provider call.

## Caller-visible interface changes

These are proposed helper shapes, not a requirement to use new parameter names.

| Caller -> owner | Rough shape and success | Failure / acceptance |
|---|---|---|
| pw-save -> SaveDocument | `-TopicPath @('topicA','section B','subsection X')` with bound vault and selected payload returns guide Path at leaf | Preflight missing inputs first; preserve incomplete status. Duplicate returns original location without unused hierarchy. REQ-1/4. |
| pw-capture -> Capture | Full named path may include missing root; existing `-ProjectId <root-id> -TopicPath <children>` remains compatible | Source evidence/URL rules unchanged; malformed, ambiguous or excessive-depth paths fail explicitly. REQ-2/4. |
| pw-file -> MoveInboxNote | Bound VaultKey, selected Inbox reference ID and full path return moved result at leaf | Validate selected reference before creation; never move a filed note, refetch, or silently change destination. REQ-2/4. |
| pw-topic -> NewTopic | Explicit create-path returns leaf ID/page, reusing existing chain | Preserve existing single-root route; no creation from browse/open/repository-binding requests. REQ-2/4. |
| pw-meetings -> manual WriteMeetingRecords | Explicit path plus admitted eligible occurrence and evidenced draft file linked records at leaf | Check existing records, eligibility, draft/source and saved SelectedTopicId before creating topics; conflicting saved choice still requires existing review flow. Scheduled path unchanged. REQ-3/4. |

Use mutually exclusive destination selectors; never silently ignore a path when TopicId,
Inbox or incompatible routing evidence was also supplied. Root-by-name matching is among
top-level topics only; children match only under the resolved parent.
The helper hides sibling matching, ancestry/depth validation and creation. Each caller
retains its own content preflight, identity, locks, success status and error reporting.

## Program flow

```mermaid
flowchart TD
    A[Explicit content and named hierarchy] --> B[Bind vault and preflight operation]
    B --> C{Already saved?}
    C -->|Yes| D[Return existing location unchanged]
    C -->|No| E[Validate full path and sibling matches]
    E --> F[Reuse chain and create missing levels]
    F --> G[Run original operation at leaf]
    G --> H[Return durable content link]
```

## Tradeoffs and open choices

- Selected: shared hierarchy resolution, effort 4/10, complexity 4/10. More handler
  touchpoints than skill-only composition, but one deterministic implementation.
- Rejected direction: separate agent-driven topic calls; effort 3/10, complexity 5/10.
  Fewer content-writer edits, but repeated instructions and cross-call coordination.
- Preserve the existing four-level depth cap rather than expanding organization scope.
- Confirmed tolerance (DEC-4): input, ambiguity, duplicate and eligibility rejections
  happen before topic creation. An actual I/O interruption after creation can leave empty
  requested topics; report it and any partial result, never claim a complete save.
  No all-or-nothing multi-file transaction or deletion rollback is promised.
- Do not add a generic destination service, new state/receipt schema, or migration.
- Operator confirmed the plan on 2026-12-31; REQ-1 through REQ-5 are all Must.

## Planning estimates

Estimated AI credits: unknown for both approaches as of 2026-12-31. No verified current
model/tier pricing, credit conversion, or comparable completed-run token basis was available;
no token or spend values are invented. Preserve configured models without changing defaults.
Includes remaining implementation, coordination, focused verification, any necessary review,
documentation, packaging and likely fixes; excludes planning already spent.
Range drivers are existing resolver reuse, meeting lock integration and regression rework.
Complexity is 4/10; the storage model exists, but content preflight and lock ordering differ
by writer. Estimates are advisory, not admission gates or spending caps.

## Optional call stacks

The flow diagram and caller table are sufficient; no extra call-stack artifact.
