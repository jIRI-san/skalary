# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- One native `personal-wiki` package. Skills: `/pw-config` (set up, inspect and change vault folders), `/pw-topic` (create and browse), `/pw-capture` (save links), `/pw-search` (plain or explicit deeper search), `/pw-meetings` (sync and review), `/pw-tasks` (due views and brief), and `/pw-overview` (open Wiki Overview). Add each as its feature becomes usable. Markdown is readable without the plugin or a particular editor. No install-time vault writes or automatic schedule registration.

## Components and boundaries

- One personal vault at a selected local path, with `%USERPROFILE%\PersonalWiki` offered on first setup (the home-directory equivalent on other hosts). The separately approved work vault has no default. One per-user settings file outside both vaults and the repository stores root selections. A topic page links to references and ideas; the task list links to meeting notes.
- Reuse PowerShell for deterministic local operations. No background worker, database, search server, embedding model, or added runtime dependency. The separately enabled Microsoft Work IQ plugin remains optional for personal use.
- Reuse local App automation for two independent triggers with shared local files, not a new service or an automation group: four-hour meeting sync and one weekday morning brief. The host owns scheduling; the brief renders local task data without model synthesis. Do not promise zero credits for an App job's initial session.
- Bundle a request-activated SDK canvas provider with the plugin. Use one panel with Topics, Meeting review, and Tasks, scoped to the explicitly selected vault. Reuse native packaging and bounded loopback rendering; the provider does not retain independent business state.

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

| Caller and owner | Proposed shape | Success and failure | Promise |
|---|---|---|---|
| Operator via `/pw-config` -> local settings owner | Inspect current selection, or confirm a new personal or work root | Show without writing; confirmed setup initializes an empty folder or attaches a recognized vault. Invalid choices leave the previous selection intact. Changing the selection leaves old notes in place; scheduling approval does not carry to a new work root | REQ-1, REQ-5, DEC-10 |
| Operator via Topics/Capture -> wiki helpers | Topic title/description/aliases; source URL, short summary, optional selected topic | Return final local link and filing outcome; ambiguous filing goes to inbox, unreadable or unauthorized content does not become a fabricated summary | REQ-1 |
| Operator via Search -> plain helper or explicit Copilot search | Query, vault scope, selected mode | Plain mode returns ranked linked matches without a model call from the helper. Explicit deeper mode returns evidence-linked matches or states what it checked and that no match was found | REQ-2, DEC-2 |
| Operator via Import -> Work IQ read route and wiki helpers | Bounded time window/time zone and approved work vault; resolved occurrence, attendance evidence, accessible artifact | Write supported results; preview unresolved attendance for operator selection; report partial coverage and missing or denied artifacts without treating them as successful imports | REQ-3, DEC-3 |
| Operator via Actions -> wiki helpers | Source-linked action/idea records or an action-status change | Editable to-do status survives repeat import; unsupported owners and dates are not guessed | REQ-4 |
| Local App tick -> meeting import owner | Work root bound to job approval, a bounded recent window, occurrence/checkpoint identities | Stop before provider access or vault writes if the configured root no longer matches. Otherwise auto-file clear evidence once, queue uncertain attendance or topic, and report incomplete coverage separately | REQ-5, DEC-6, DEC-10 |
| Morning trigger or Tasks view -> local due-date reader | Selected vault, local as-of date, open tasks with optional due dates | Show overdue, today and later through Friday without model synthesis; undated remains separate; failed reads do not appear as an empty workload | REQ-6, DEC-7 |
| Operator via overview -> wiki reader and meeting decision owner | Select vault, topic or view; explicit review action for a visible candidate and its revision | Browse linked notes and tasks; persist confirm, dismiss or topic choice; refresh on stale state and apply a saved decision via the normal importer, without Work IQ calls from the canvas | REQ-7, DEC-8 |

The helpers own confinement, safe serialization, and repeat-write handling. Work IQ owns provider protocol and access; the importer maps only supported documented returns and never derives provider credentials or substitutes another provider.

## Program flow

```mermaid
flowchart TD
    Config[Explicit vault setup or switch] --> Roots[Per-user vault settings]
    Roots --> Personal[Personal Markdown vault]
    Roots --> Gate[Approved work scope]
    Capture[Topic or link capture] --> Personal[Personal Markdown vault]
    Query[Scoped wiki query] --> Plain[Plain local search]
    Query -->|Explicit deeper request| Deeper[Bounded Copilot search]
    Plain --> Results[Linked matches or honest miss]
    Deeper --> Results
    Import[Requested work import] --> Gate[Approved work scope]
    Tick[Enabled local App tick] --> Gate
    Gate --> Read[Work IQ: Outlook occurrence and Teams evidence]
    Read -->|Attendance or topic uncertain| Review[Durable review queue]
    Read -->|Evidence and topic clear| Work[Work vault: meeting, actions and ideas]
    Review -->|Explicit decision| Import
    Personal --> Overview[Overview canvas]
    Work --> Overview
    Review --> Overview
    Work --> Due[Deterministic due-date view]
    Due --> Overview
    Due --> Brief[Weekday morning brief]
```

## Tradeoffs and open choices

- Prefer plain search and explicit Copilot retrieval to local hybrid search: no additional runtime or model download; semantic recall is bounded by the topic catalog and candidates shown. Report limits rather than claiming exhaustive search. Deeper mode gets at most 20 topic descriptions and 12 note summaries within a combined 6 KiB input budget for wiki content; no full-note load in a search-only request. A user can choose a topic or narrow and retry. This proposed context budget does not estimate provider credits.
- Use short summaries for work records, not archived raw transcripts. Calendar membership does not establish attendance. Use documented attendance data where accessible or identified transcript participation, and batch-review everything else before reading more or writing it.
- Use the requested past date range and time zone; for an unqualified recent-meetings request, propose showing and using the preceding seven days, excluding canceled and in-progress occurrences.
- No prototype planned. If plain/assisted search cannot retrieve the paraphrase fixture without reading the vault, revise the bounded retrieval approach rather than adding dependencies without agreement.
- Use one configuration skill for setup and later changes rather than a separate initializer. Repointing is sufficient; the plugin will not move files, merge vaults or index an arbitrary Markdown folder.
- The operator selected best-effort App-local scheduling over qualifying a separate always-on host. No backlog replay when asleep or offline; the next admitted run scans one bounded window, reports coverage and reuses stable occurrence identities to avoid unchanged artifact reads and classifications. Provider revision or equivalent reliable evidence controls when reanalysis is warranted; if unknown, report limits rather than assuming freshness.
- Proposed mornings are weekdays at 08:00 local, with one fresh brief per vault/date. Show open overdue and due-today tasks separately from those due after today through Friday, and allow browsing a chosen day or workweek. No external notification or unscheduled delivery; the local overview shows the dated brief and its freshness.

## Planning estimates

**Rough implementation effort:** 3-5 working days, assuming existing native packaging helpers and fixture patterns, one PowerShell-backed vault, and documented Work IQ operations. Excludes corporate live qualification.

**Complexity:** 5/10. Local files and search are small; recurrence identity, partial artifact availability, explicit model dispatch and preserving edited tasks carry the uncertainty.

**Schedule/overview amendment:** add roughly 2-4 working days (5-9 total including the original draft). Assumes native App triggers and in-box canvas SDK support with synthetic provider responses. Revised complexity: 7/10 because local permissions, scheduled session capability, stale decisions and canvas reload are cross-surface concerns. Live corporate qualification is excluded from both estimates.

**Vault setup amendment:** add roughly 2-4 hours for the shared local settings and setup checks. Incremental complexity: 3/10; the main interaction is keeping existing work job approval bound to its original root.

## Optional call stacks

The flow above is sufficient; no new public API or service process is proposed.
