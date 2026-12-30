# Personal wiki extension design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Selected direction: optional repository bindings turn existing topics into projects.
  Add a native `pw-save` skill for selected files and conversation explanations with
  associated attachments. A unique repository match selects the topic; an explicit
  destination overrides it. On no unique match, offer top-level topics and Inbox
  and wait for selection (REQ-1, REQ-2; DEC-1, DEC-4, DEC-5).
- Store a durable Markdown note/index with the original file or explanation and its
  copied attachments. Keep the existing directory model; a local bundle subfolder
  is an implementation option, not a new project hierarchy. Return the saved location.
- Extend metadata discovery and scoped overview browsing for these guides. Keep
  original file opening outside any new embedded binary renderer (REQ-3).
- Teams meetings already use Work IQ. Saved-message and reminder intake extend the
  work task workflow only where supported reads and source identity can be established.

## Components and boundaries

- Reuse the personal-wiki package, local helper, topic catalog, search and overview.
- Host tools own authenticated Work IQ reads; local helpers own filing and task projection.
- No separate project entity, database or service is proposed. Topic bindings can be
  small optional metadata owned by the existing topic helper. Preserve the current
  six-line topic header rather than forcing migration.
- Extend `pw-topic` for explicit binding changes, the shared helper for save/routing,
  and `pw-tasks` with an explicit Teams intake route distinct from its local read route.
  Exact action names and private helper split remain implementation choices.
- Update the native manifest and generated publisher inventory as required, using the
  existing tooling. Do not create consumer `.github` skill/agent copies.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

| Caller -> owner | Rough input/output shape | Success, failure and acceptance | Hidden complexity |
|---|---|---|---|
| Explicit save request -> `pw-save` -> local writer | Selected original file or Markdown explanation, associated file paths, title/summary, vault root/ID, explicit topic/Inbox or repository identity -> saved/existing local note and bundle links | Save a complete readable bundle independent of temporary session files. Ambiguous content asks for selection. Unavailable declared files report incomplete and ask whether to exclude an attachment. Repeated content preserves existing edits; changed content retains the old capture. REQ-1; DEC-4, DEC-6. | File copying, safe names, relative attachment links, duplicate identity and existing vault admission. No implicit whole-folder scan or external-resource fetch. |
| Explicit topic binding/save -> topic catalog and router | Topic ID plus sanitized repository identities; active checkout origin -> unique topic or destination options | Equivalent ordinary origin forms and worktrees match. Explicit destination wins. Missing/ambiguous match offers top-level topics and Inbox before writing; no binding side effect. REQ-2; DEC-1, DEC-5, DEC-10. | Remote normalization and optional backward-compatible metadata; no checkout-folder identity or cross-vault guessing. |
| Search/overview -> existing scoped note readers | Query or selected topic/note ID -> saved guide metadata, bounded preview and local original/attachment locations | Find guides in a topic or Inbox without binary extraction. Retain scoped inert preview and existing size limit; larger/original files stay readable in the vault. REQ-3. | New note-kind discovery and source-location presentation, not an arbitrary-file server or binary renderer. |
| Explicit intake or separately source-approved visit -> host Work IQ reads -> local task intake | Approved account/scope, verified source status and message ID/link, supported reminder metadata -> imported/existing task links and per-source coverage | Attempt supported reads; if enumeration is unavailable, an interactive import asks for exact links, retry later or cancel. A scheduled visit reports the gap without a blocking question. A denied route stops; unknown identity is not saved membership. REQ-4, REQ-5; DEC-3, DEC-7, DEC-8. | Distinguishing unsupported reads from an empty collection, exact-link resolution, account identity and source status; no guessed endpoints or application-permission export fallback. |
| Local task view/brief/overview -> canonical Markdown task reader | Open checkbox rows with supported dates -> existing overdue/today/week/undated projection | Imported saved items are review tasks; dates come from supported reminders or explicit user input. Same message/account has one task and retains local edits/completion. Viewing makes no provider call. REQ-5; DEC-7. | Identity reconciliation and projection reuse; no Teams completion write-back or new notification system. |

## Program flow

```mermaid
flowchart TD
    A[Selected file or conversation explanation] --> B[Explicit selected vault]
    B --> C{Explicit destination or unique repository match?}
    C -->|Yes| E[Copy document and associated attachments]
    C -->|No| D[Ask: existing top-level topics or Inbox]
    D --> E
    E --> F[Local search and Wiki Overview]
    G[Approved Teams intake] --> H{Supported Work IQ enumeration?}
    H -->|Yes| I[Verified source-linked observations]
    H -->|Unavailable, interactive| J[Ask for exact message links, retry later or cancel]
    H -->|Unavailable, scheduled| K[Report blocked source without prompting]
    J --> I
    I --> L[Canonical local review tasks]
    L --> M[Task view, morning brief and overview]
```

The diagram omits error edges for readability. Permission denial stops the affected
read; cancellation writes no new capture for that request. A changed vault identity
stops a pending write. Source-specific partial results retain their actual coverage.

## Tradeoffs and open choices

- Selected: extend topics into projects. Smallest useful change, retaining existing
  navigation and storage. Limitation: projects are topics, not containers of topics.
- Not selected: separate projects with repository bindings and associated topics.
  Offers a richer hierarchy but adds storage relationships and navigation work.
  Discussed estimate: 5-9 implementation days, effort 7/10, complexity 7/10.
- Selected fallback (DEC-3): ask for explicit message links during an interactive import
  when supported automatic enumeration is unavailable. Scheduled visits report the blocked
  source without prompting; plain local task viewing makes no provider call. Links alone
  do not provide reminder dates. Permission denial stops the affected read.
- Selected: files and conversation-only explanations, rather than files only (DEC-4).
  Preserve the selected explanation as Markdown, not a full conversation transcript.
- Selected: ask for a destination on no unique match, including existing top-level
  topics and Inbox (DEC-5), rather than quietly filing unmatched documents into Inbox.
- Final planning gate resolved on 2026-12-30: the operator confirmed all five requirements
  as Must, together with the intent, functional alternative, risks and selected bounds.
- Reminder clarification: native Teams message reminders, with operator permission to
  omit if not public. Microsoft Support publicly documents Remind me and its reminder
  view; this establishes documented product behavior, not rollout status or API access.
- Capability evidence: current public Work IQ Teams read/extended route indexes contain
  no documented saved-collection or reminder recipe. This is not proof of API absence.
  Graph v1.0 chats/getAllMessages can return saved channel-message copies, but its
  documented permissions are application-only, not delegated. It is not a verified
  Work IQ saved-collection route and does not establish complete saved-message coverage.
  No tenant access, app registration or export permission change is proposed.
- Confirmed condition/behavior/exception summaries:
  - Condition: an explicitly included attachment is unavailable. Behavior: report an
    incomplete save and ask about exclusion. Exception: the operator explicitly excludes
    it before a complete save can be reported.
  - Condition: selected content is unchanged. Behavior: return its existing capture.
    Exception: changed content is a new capture, not permission to overwrite hand edits.
  - Condition: a source lacks supported enumeration. Behavior: interactive link fallback
    or noninteractive limitation reporting. Exception: a policy denial stops the denied
    read; neither a link nor a different provider bypasses it.
  - Condition: a reminder provides a supported date. Behavior: project it in the chosen
    named zone and retain its original timestamp. Exception: link-only evidence without
    an explicit user date remains undated.
- Source and live-host proof remain separate. Fixture acceptance deliberately permits
  completion of a supported manual-link route without claiming automatic Saved/Reminders
  discovery or live tenant qualification. Approval to add sources to an existing job is
  separate from its previous meeting-only approval.

## Planning estimates

**Rough implementation effort:** 3-6 days for the selected direction. Assumes supported
provider reads and host-accessible artifact files. This is a planning estimate, not
measured duration; unsupported provider features may change the scope or estimate.

The discussion also estimated the explicit-link fallback at 1-2 additional days and
conversation-only capture at another half to one day. Keep these visible rather than
silently replacing the original estimate. **Combined planning range: roughly 4.5-9 days**
if those paths cannot reuse existing implementation work; this is not a sum of measured
durations. Stop provider research once supported routes are exhausted and use the selected
fallback, rather than building a new connector or authentication path.

**Effort:** 5/10.

**Complexity:** 6/10. Provider coverage and attachment handling are the main uncertainties;
topic metadata and repository matching are local extensions.

## Optional call stacks

The component table and flow above are sufficient; private helper call stacks remain
implementation choices.

## Direct draft review

- First usable slice: select an existing topic or Inbox, save one explanation with an
  image, remove the temporary source and read the saved copy. No repository binding,
  provider account, discovery upgrade or live schedule is a prerequisite.
- The original request keeps Work IQ as the meeting and Teams source. Existing meeting
  behavior is regression coverage, not an invented replacement implementation.
- Review trace: REQ-1 capture, REQ-2 routing, REQ-3 findability, REQ-4 automatic/explicit-link
  intake, REQ-5 local task integration. Each has a focused synthetic/native proof below.
- No independent review selected: the known consequential provider uncertainty is exposed
  as the accepted fallback decision, not something another model can qualify without tools.
- Estimates and source capabilities are planning assumptions, not execution admission
  promises. No implementation evidence or tenant result is claimed by this draft.
