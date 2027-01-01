# Approved Design

<!--
Lightweight RFC for operator review: outcome, proposed behavior, boundaries, important flows, tradeoffs, and
open choices. Requirements and decisions remain in their own assets and are linked, not duplicated.
Replace every TBD and confirm the result with the operator before detailed plan drafting.
-->

## Outcome and proposed behavior

- Add named rule management to `/pw-config` and reuse the approved local meeting visit. For a match, create a normal review checkbox with the short paraphrase and returned occurrence source beside it. Clear or unclear wiki topic routing does not determine rule eligibility (REQ-1).
- Reuse Tasks and brief for task state. Show saved positive matches under Meeting review using the rule label at match time, meeting identity, and short context (REQ-3).

## Components and boundaries

- **Chat config:** local profile-side rules bound to the selected vault key, separate from the current vault-selection record so switching vaults does not migrate or overwrite rules. Store rules only after previewed, explicit chat confirmation. Missing config means zero rules; invalid or stale config is reported (REQ-2, DEC-1).
- **Approved visit:** reuse account, window, attendance and exact artifact evidence. For an opted-in transcript visit, evaluate all enabled rules in one bounded pass per eligible readable transcript, reusing its content for ordinary drafting where possible. No new provider or second scan of old meetings (DEC-2).
- **Local output:** prefer one no-clobber Markdown task list per work-account/occurrence/rule key in `tasks/`. Keep bounded provenance (rule ID/label snapshot, occurrence title/time, exact source and short paraphrase) separate from the editable checkbox. Reuse existing file confinement, safe text/link handling and task reader/editor (DEC-3).
- **Retry and normal filing:** validate the active rule revision and typed results under the existing scheduled writer boundary. Accept an occurrence's rule outcomes and write matches before ordinary filing can mark that occurrence settled. Invalid/missing expected outcomes leave that occurrence incomplete, not a no-match; other valid occurrences can continue within existing coverage. No new checkpoint or negative-result journal (DEC-4).

## Caller-visible interface changes

<!--
For each new/changed module or integration boundary, show caller -> owner, a rough call/data sketch,
success and failure scenarios, and acceptance. Link each binding promise to a requirement or decision
in the protected criteria. Describe the complexity the owner hides; private implementation stays delegated.
For internal-only work, state "No caller-visible boundary change" and why; do not invent an interface.
Present these promises in the existing final planning confirmation, not a separate approval gate.
-->

| Caller -> owner | Sketch and success | Failure | Proof |
| --- | --- | --- | --- |
| Wiki chat -> local config | List or preview/apply add, edit, pause against bound vault and config revision. Stable ID is returned and survives a rename. Config owns safe storage and revision checks. | Switched vault or stale preview: report and write nothing; no effect on provider approval. | REQ-1, REQ-2 / DEC-1 |
| Scheduled skill -> local visit helper | Pass existing evidence receipt, active rule-set revision, and per-occurrence typed `match` / `no-match` outcomes keyed by rule ID. A match carries short derived text only. Helper validates source identity and authors the trusted metadata. | Unapproved job, blocked/missing transcript, wrong artifact, stale config or malformed result cannot write that match. No transcript body, fake citation or inferred no-match. | REQ-1, REQ-2 / DEC-2, DEC-4 |
| Canonical task reader and Overview -> local records | Existing checkbox reader includes the task in the next generated brief. The canvas projects saved rule label, meeting title/time and reason from matching records, independently of the transient review queue. | No rules or matches is an empty list, not a failed review. Invalid or inaccessible match data is an explicit error or warning, not a provider fetch. | REQ-1, REQ-3 / DEC-3 |

## Program flow

```mermaid
flowchart TD
    A[Confirmed wiki chat edit] --> B[Bound named rules]
    B --> C[Approved Local App visit]
    D[Exact eligible transcript via Work IQ] --> C
    C --> E[Validate scoped rule outcomes locally]
    E -->|Matched| F[Canonical task and saved match context]
    E -->|Incomplete| G[Report gap without recording a negative]
    F --> H[Next generated weekday brief]
    F --> I[Read-only matches in Meeting review]
```

## Tradeoffs and open choices

- Selected: wiki chat owns named rules, so edits do not require replacing the job prompt. The smaller job-prompt-only approach saved a config surface but gave up wiki chat listing and lifecycle; it was not selected.
- Retain positive match records with their task instead of adding a database, rules language, new schedule or separate run ledger. Rule quality is tested with synthetic examples; readiness with a real transcript policy and a particular App model remains an operator qualification, not inferred from fixtures.
- The eligible transcript path may run before topic routing, which keeps an unknown topic from hiding a desired task. This is limited to jobs with explicit approval for transcript rule processing and local retention. Leave a saved brief untouched if a match arrives after it was generated.

## Planning estimates

- **Estimated remaining implementation AI credits:** unknown for chat config and job-prompt-only. The installed workflow maps standard implementation to `gpt-6.2-sol` and App coordination/finalization to `gpt-6.3-astra`; no comparable measured run or defensible model-rate and token-category scenario was available as of 2026-12-31. This estimate would cover implementation, orchestration, focused verification, review and rework; excludes planning already spent, live tenant qualification, and ongoing rule runs. Transcript evidence/retry and canvas integration are the main uncertainties.
- **Complexity:** 5/10 for chat config (staleness and retry safety around an existing host boundary); 4/10 for job-prompt-only (no lifecycle UI or profile store, but still needs identity and duplicate protection). Proposed effort: 4/10 and 3/10 respectively. No model, effort or context defaults change.

## Optional call stacks

The flow above is sufficient; private helper decomposition is not a caller promise.
