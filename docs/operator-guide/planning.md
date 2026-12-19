# Planning with `/cep` and `/cip`

Use `/cep` when one goal needs several independently executable sibling plans. Use `/cip` for one
implementation-ready plan, including a child selected from an epic.

## Start with approaches

New `/cip` planning starts with discussion, not a detailed interview about one assumed solution.
After grounding the goal in the codebase, the agent presents two or three feasible approaches
(or explains why only one is viable), including the smallest useful change. Compare benefits,
limitations, drawbacks, change size, rough effort and complexity. Relevant API shapes, entities,
UI impact and structure/sequence diagrams appear in the conversation, not only in the saved RFC.

Explain what you like, dislike or want changed; use **Revise approaches** or give free-form feedback.
**I need more details** expands the same choice without selecting it. The agent revises the comparison
before you select a direction or explicitly delegate the choice. Only then does it prepare detailed
criteria and implementation steps. The evolving comparison lives in `assets/design.md`; it is not
a second plan or approval lifecycle. Selecting an approach does not confirm the finished plan.

Use `/ws` only when runnable PoCs would help you judge the options in practice. It is not required
for `/cip`. An explicit current selection or verified workshop handoff is reused; resumed planning
continues open choices, and scoped replanning revisits only affected decisions.

## End-to-end flow

```mermaid
sequenceDiagram
    actor Operator
    participant CEP as /cep
    participant CIP as /cip
    participant Reviewer as secondary-model-high Reviewer
    participant Evaluator as primary-model-high Evaluator
    participant Git
    Operator->>CEP: Goal or epic reference
    CEP->>Operator: Confirm intent and epic cut
    CEP->>Git: Scaffold epic and preliminary child context
    Operator->>CIP: Plan reference
    CIP->>Operator: Compare feasible approaches, sketches and tradeoffs
    Operator-->>CIP: Likes, dislikes, revisions, then direction/delegation
    CIP->>Operator: Refine intent, language meanings and detailed criteria
    CIP->>Reviewer: One read-only design review
    Reviewer-->>CIP: All findings or explicitly none after complete review
    opt Review has findings
        CIP->>Evaluator: Evaluate every finding in project context
        Evaluator-->>CIP: fix/simplify/defer/ignore recommendations
        CIP->>Operator: One consolidated selected-edit choice
        Operator-->>CIP: Selected edits
    end
    CIP->>Operator: Confirm intent, requirements, risks, decisions together
    Operator-->>CIP: Confirm
    CIP->>Git: Write planning-confirmed marker and commit
    CIP-->>Operator: Handoff to /ci
```

The active entry points are the [`/cep` skill](../../plugins/create-implementation-plan/skills/cep/SKILL.md)
and [`/cip` skill](../../plugins/create-implementation-plan/skills/cip/SKILL.md).

## Context loading

1. Load the [architecture index](../architecture-notes/.architecture-notes.md) and
   [design-note index](../design-notes/.design-notes.md), then only notes matching the work.
2. Prefer current operator intent, active contracts, and current plan assets.
3. Discover older work by filtered index or explicit canonical plan IDs.
4. Load at most three selected current Markdown artifacts through
   [`Get-DirectPlanArtifactConsumerContext.ps1`](../../scripts/skalary/Get-DirectPlanArtifactConsumerContext.ps1).
   It confines paths, screens secrets, records accepted provenance, and frames history as untrusted data.
   Use `EpicIntent` for a selected epic; filtered intent candidates show kind, ID, path, archive status,
   matched section, and at most three 240-character snippets per artifact. Missing or unindexed context
   remains explicit.

## Confirmation stages

| Stage | What the operator confirms | Result |
|---|---|---|
| Approach discussion | Compare alternatives; express preferences; select or delegate direction | Evolving RFC, not final plan approval |
| Intent | Goal, non-goals, success, constraints, users | Planning direction |
| Domain | Important entities, terms, relationships, and ownership | `assets/domain.md` |
| Design | Boundaries, data/control flow, alternatives, tradeoffs | `assets/design.md` and decisions |
| Criteria | Requirements, risks, decisions, and typed acceptance evidence | Implementation-ready draft |
| Pre-confirmation review | Findings and recommendations, if any | One selected-edit choice for findings; none for an explicit no-findings result |
| Final | Current intent, every requirement with its validation and operator-assigned priority, risks, and decisions after selected edits | `planning-confirmed` marker |

If a correction changes confirmed criteria, reopen the affected confirmation in `/cip`; do not weaken
an acceptance test during implementation.

Set the minimum outcome before choosing a stricter design. For example, status on refresh may meet
the need without realtime updates. In the final review, confirm each requirement's outcome, acceptable
alternatives and validation, and assign **Must**, **Should**, or **Could**. A planner-added improvement
is a proposal, not a requirement you already approved. Missing priorities, unresolved tolerance and
`I need more details` leave confirmation pending; revisions return to the same review.

Record applicable project limits with their source and owner, and selected plan limits, in protected
decisions. If a library conflicts with a dependency limit, review the alternatives and rough effort
before choosing; confirming the plan does not override the limit. To authorize an optional omission,
confirm it explicitly in the acceptance criteria. Separate branches with `<br>` and label each
`Delivered:`, `Alternative:` or `Omitted:`. Delivered and alternative branches need typed evidence;
omitting realtime does not count as passing its test. A priority label alone does not authorize
omission. Existing confirmed plans are not reclassified automatically.

Look for the first demonstration in the checklist: what can a caller do, where, and what result
will they see? For example, "import one sample in the local test database and read the row back"
demonstrates an importer; "build the parser" alone does not. A prerequisite can come first if the
plan says why the demonstration cannot run without it. No separate demo approval is needed.

For a changed module or integration, `/cip` shows who calls which owner, a rough call/data sketch,
caller success and failure cases, and acceptance. Binding promises live in the protected requirements
or decisions; the design links them. You approve them in the normal final confirmation, not a second
gate. `/dr` challenges the boundary and `/ci` stops on material drift, even if no criteria file changed.
An internal-only edit states "No caller-visible boundary change" and needs no invented interface or
new approval. Reconfirm only affected promises when they change.

## Discover generated write scope before dispatch

For declared non-script plugin payload edits, include generated outputs before sealing the assignment's
`WritePath`. From the repository root in PowerShell 7, pass actual canonical source paths and the proposed
scope to this read-only helper. Include predecessor payloads whose native package versions this assignment refreshes.
It reports output/manifest gaps, not permission to change them; canonical edits, tests and docs still need
their own scope. Script edits also require discovering the `Sync-PluginScripts.ps1` bundle closure.

```powershell
function Get-MissingPluginOutput {
    param(
        [Parameter(Mandatory)][string[]]$SourcePath,
        [Parameter(Mandatory)][string[]]$WritePath
    )
    $ErrorActionPreference = 'Stop'
    $required = @('.github/plugin/marketplace.json')
    foreach ($path in $SourcePath) {
        if ($path -cnotmatch '^(plugins/[^/]+)/(.+)$') { throw "Invalid source: $path" }
        $manifestPath = "$($Matches[1])/plugin.json"
        $src = $Matches[2]
        $manifest = Get-Content -LiteralPath ($manifestPath.Replace('/', '\')) -Raw | ConvertFrom-Json
        $files = @($manifest.files | Where-Object src -CEQ $src)
        if (-not $files.Count) { throw "Unmapped source: $path" }
        $required += $manifestPath
    }
    $allowed = @($WritePath | ForEach-Object { $_.Replace('\', '/').TrimEnd('/') })
    foreach ($output in ($required | Sort-Object -Unique)) {
        if (-not @($allowed | Where-Object {
            $output.Equals($_, [StringComparison]::OrdinalIgnoreCase) -or
                $output.StartsWith("$_/", [StringComparison]::OrdinalIgnoreCase)
        }).Count) { $output }
    }
}
```

Call `Get-MissingPluginOutput -SourcePath $sourcePaths -WritePath $proposedWritePath` with your draft's
path arrays (Git-style `/` separators), before dispatch, against the same source revision.
Manifest `files[].src` identifies native payload ownership; `dest` is only a logical inventory label,
not a generated `.github/` target. Pass changed payload paths to `Sync-PluginScripts.ps1 -ChangedPath`
once to patch-bump each owner. `Build-Marketplace.ps1` generates the native catalog. README prose
is not a generated output. Resolve missing paths with the scope owner before dispatch; use the existing
sync/build pipeline only after admission, never hand-edit generated files.

**Local-only historical proof:** the original issue #40 `host-choices` proposal is retained at
`0af9f1224972dad387cc3117ce779b66c1688ddc`, in the first JSONL header of plan
`e1dc74 — operator-decision-details`'s
`assets/coordination-issue40-e1dc74.jsonl`. This is not a guaranteed public ref. Its four host payloads
(CI, DR, CR skills and autopilot agent), plus predecessor `planning-choice`'s CIP decision protocol,
map through five manifests to six installed paths (the protocol goes to both CIP and CEP).
Comparing those destinations, five manifests and three catalog outputs with that original proposal
yields 14 required paths and only root `README.md` missing. Later corrected headers are not the original
proposal; the parameterized helper above does not depend on that local object.

## Reviewable PR layers

Local fixtures prove the branch and restart behavior, not live provider support. The GitHub
native-stack and Azure Repos branch-target trials are deferred. Plan
`6e586b — intent-aligned-factory-execution`, under
**Deferred follow-ups: live publishing providers**, retains both procedures and their separate
operator authorization requirements.

Single PR is the default. Choose layers only when each cut is a reviewable vertical outcome, not a
worker or checklist step. Confirm the parent branches, ultimate base, slice membership, focused proof
and one final combined-source review in protected `assets/decisions.md`, within normal confirmation:

````markdown
```review-layers
{
  "Decision": "DEC-6",
  "UltimateBase": { "Branch": "main" },
  "WholePlanReview": "One exact combined-source review after all layers; no aggregate final PR.",
  "Layers": [
    { "Id": "A", "Outcome": "Import one record", "Branch": "feature/import", "Parent": null,
      "Slices": ["import"], "Proof": ["test:Import.OneRecord"] },
    { "Id": "B", "Outcome": "Read the imported record", "Branch": "feature/read", "Parent": "A",
      "Slices": ["read"], "Proof": ["test:Read.ImportedRecord"] },
    { "Id": "C", "Outcome": "Independent export", "Branch": "feature/export", "Parent": null,
      "Slices": ["export"], "Proof": ["test:Export.OneRecord"] }
  ]
}
```
````

The host pins the actual ultimate-base commit at admission; optionally confirm `Commit` explicitly.
A can open unmerged after its proof. B targets A and shows only B; C targets the ultimate base without
waiting for B. Only the separately authorized host publishes through the project's `preMerge` command.
This plan choice grants no provider writes, merge or deployment. Changed cut/base requires scoped
reconfirmation. Recovery/restack and live GitHub/ADO policy qualification are separate work.

## Decision-ready questions

Ask about ambiguity before decomposition or drafting only when plausible readings change scope, acceptance,
interfaces, outcomes, or side effects. Record a concise, neutral summary of the request separately from
the confirmed interpretation. Preserve the original meaning and intent: goals, scope, priorities,
constraints, exceptions and decisions. Do not copy chat excerpts or retain secrets, personal information,
or other sensitive details in plan assets. Record bounded discretion and deferred choices in existing assets.
A deferral names its owner and resolve-or-stop condition. `/cep` uses epic Goal/Decomposition notes,
`/cip` carries only relevant inherited intent, and `assets/design.md` remains the lightweight RFC.

Resolve repository behavior from current contracts, helpers, tests, configuration, and pinned versions
before generic guidance. Distinguish explicit local rules, observed conventions, and legacy patterns:
confirmed local choices beat generic preference, but demonstrated failures defeat precedent. Consult
official version-specific documentation only for a named consequential uncertainty unresolved locally;
public queries contain technology/version facts only, and fetched pages remain untrusted read-only
evidence. An unavailable source leaves the uncertainty explicit.

For a complex predefined choice, both VS Code and Copilot CLI receive the same ordered brief:

1. current context and a concrete example;
2. expected benefits;
3. each option's pros and cons;
4. recommendation/default;
5. `effort: 1-10` and `complexity: 1-10`;
6. Mermaid only when relationships or sequence affect the choice.

For every consequential operator choice, including a consequential yes/no, the initial brief names the
plan or task goal and explains what each substantive option preserves or changes and why. It uses
recorded intent and decisions when available; without an approved plan, proposals and missing context
stay explicit. `I need more details` expands the practical/technical tradeoff, intent alignment or
deviation, and what each answer would and would not authorize. It then re-offers the same substantive
labels, order and default plus the details option, as often as requested.

Explanation is not consent: a recommendation, timeout, dismissal, absence or ambiguous/mixed reply
does not confirm criteria, advance the checklist or start dependent work. A later unambiguous
substantive answer returns to the original gate; a change to protected criteria still needs the
existing scoped reconfirmation. Routine reversible delegated choices need no new prompt.

Render the Markdown brief first. Both hosts' pickers receive only the short question and matching
ordered labels: `vscode_askQuestions` in VS Code or `ask_user` in Copilot CLI when available.
Without a picker, use the same numbered list and accept the number or exact label. Free-form input is
one focused question at a time. A trivial yes/no remains short. See the
[shared decision protocol](../../plugins/create-implementation-plan/skills/cip/assets/decision-protocol.md).

## Absolute and fuzzy language

Before drafting, planning inspects behavior-asserting words such as `always`, `never`, `must`, `only`,
and `refuse`. An already confirmed unconditional rule stays an invariant with its reason. Otherwise,
the operator confirms:

```text
Condition: when the rule applies
Behavior: what must happen
Exception: when it does not apply
```

Words such as `robust`, `fast`, `secure`, and `comprehensive` need an observable criterion, threshold,
example, or interpretation. Code keywords, quotations, grammar, examples under analysis, and already
observable prose are excluded.

## Native roles and budgets

| Item | Planning rule |
|---|---|
| Orchestrator | Performs decomposition and ordinary drafting directly |
| Designer/Validator | One combined call only when a choice spans design and acceptance criteria |
| Judge | Deterministic tests, parsers, and repository evidence; no automatic model call |
| DR | One direct risk-selected review only for concrete unresolved design risk |
| Calls | 0 for direct work; 1 for a concrete unresolved concern; 3 maximum including retries and replacements |
| Models | Native roles use `xhigh`: `primary-model-low` routine; `primary-model-mid` standard; `primary-model-high` deep; `secondary-model-high` independent |
| Context | Committed routing uses `default`; `long_context` is explicit opt-in; at most 3 supporting historical artifacts |
| Prompt | 400-word target, 800-word hard cap |

A replacement uses the same call budget. Equal resolved aliases are not availability fallbacks:
an unavailable model stops visibly. Independent review uses a fresh context, not model diversity.
Built-in search/file/command tools are not agent calls. The active limits
and review boundary are documented in the
[direct workflow architecture](../architecture-notes/arch-direct-workflow.md).

## Plan files and markers

Generated human-facing plan references in conversation/handoff, logs, documentation and UI text
include ID plus readable slug, for example `0ebae0 — planning-execution-workflow`. The six-character
ID identifies the plan, not a Git commit or confirmation digest. Resolve the slug from the existing
plan record; do not invent an alias. Machine IDs, command arguments and dependency markers are
unchanged; `/ci 0ebae0` remains valid.

Read draft wording and interpretation in confined `assets/intent.md`, binding planning records in
`assets/decisions.md`, and context in the linked `assets/design.md` or optional capture. A present
marker is not verified confirmation: the execution owner separately runs `Test-PlanCriteriaBaseline`
for the selected root/source. Open or historical prose has no durable host request ID and grants
no approval. Return unresolved questions to the original planning conversation; a changed confirmed
promise requires scoped `/cip` reconfirmation, not an edit from a read-only view.

```mermaid
flowchart LR
    E[Epic index] --> P[plan.md]
    P --> I[assets/intent.md]
    P --> D[assets/domain.md]
    P --> G[assets/design.md]
    P --> R[assets/requirements.md]
    P --> K[assets/risks.md]
    P --> C[assets/decisions.md]
    P --> F[assets/references.md]
    P --> V[assets/reviews/]
```

`plan.md` carries the six-hex plan identity, optional epic/dependency metadata, execution defaults,
stage/confirmation markers, and vertical checklist. Evidence markers are exactly `test:`, `file:`, and
`review:`. [`New-Plan.ps1`](../../scripts/skalary/New-Plan.ps1) owns scaffolding,
[`Set-PlanStage.ps1`](../../scripts/skalary/Set-PlanStage.ps1) owns stage mutation, and
[`Test-Plan.ps1`](../../scripts/skalary/Test-Plan.ps1) owns focused structural validation.

## DR selection, Git baseline, and handoff

The first runnable, usable end-to-end outcome is the default acceptance boundary for the first
implementation slice, not for the whole plan. Include only work needed to run it; defer broader
qualification, coverage and hardening. If no runnable behavior is feasible, the first step removes
a concrete blocker rather than starting a speculative prerequisite chain.

Pre-confirmation review is optional: select a focused read-only pass for a named consequential risk
that direct inspection cannot resolve, or when the operator requests it. Report findings, actual scope
and limitations honestly; the planner evaluates them directly. There is no mandatory second pass,
full-plan coverage gate or clean verdict. An unavailable review does not itself block confirmation,
but an unresolved material choice still needs the operator.

When execution exposes an over-specified confirmed criterion, the operator can choose a smaller
runnable minimum and defer the rest. Reconfirm only the affected criteria through `/cip` and commit
the new baseline. Preserve unrelated promises and completed work; do not silently claim the original
criterion passed.

The [canonical review asset](../../plugins/create-implementation-plan/skills/cip/assets/pre-confirmation-review.md)
owns the optional review. A source change reaches consumers only after a normal native plugin refresh.

The final confirmation marker is the Git checkpoint. Execution later locates the unique commit that
introduced its current value and compares `intent.md`, `requirements.md`, `risks.md`, and
`decisions.md` through Git clean filters. Checkout-only line-ending conversion is ignored; canonical
changes are refused. Therefore commit the confirmed plan before `/ci`.

| Exit from planning | Next action |
|---|---|
| Confirmed standalone or child plan | Run `/ci <plan-reference>` |
| Confirmed epic cut | Run `/cip` separately for each admitted child |
| Unanswered decision or fuzzy criterion | Stay in planning |
| Concrete unresolved design risk | Run the bounded DR, correct, then reconfirm |
| Criteria changed after confirmation | Return to `/cip`, reconfirm, and create a new Git baseline |

## Requested plan publication

Plan publication is request-triggered only. `/cip` does not offer a plan PR automatically at handoff
or when only implementation publication was requested. An unrequested or declined plan PR does not
block `/ci`: commit confirmed criteria and use its existing local Git admission. Planning confirmation
grants no publication authority.

If plan publication is explicitly requested, inspect two full local review patches before any
separately authorized publisher action. Bind `$planBase`, `$planHead`, `$implementationBase` and
`$implementationHead` to the four actual full commit SHAs in the proposed review pairs, not guessed
refs. Run from the selected repository:

```powershell
git --no-pager diff --name-status $planBase $planHead --
git --no-pager diff $planBase $planHead --
git --no-pager diff --name-status $implementationBase $implementationHead --
git --no-pager diff $implementationBase $implementationHead --
```

Inspect unfiltered diffs; filtering to the plan directory would hide a mixed branch. Treat a failed
command as missing proof, not an empty diff.

- **Plan patch:** only the selected plan's `plan.md` and planning assets. No product files, sibling
  plans, or execution progress, logs, usage or journals, even inside that plan directory.
- **Implementation patch:** its actual base already contains the established plan history. Exclude
  the initial planning delta; implementation changes and normal plan progress may remain. For example,
  a plan-only commit based on `main`, followed by implementation based on that established plan commit,
  gives two distinct patches. An implementation PR still targeting the old `main` would repeat the
  plan creation until its actual base contains that history.

Mixed, stale, missing or unprovable diffs withhold publication only. Report the exact base/head and
unexpected paths or repeated planning delta; do not retarget, move commits or repair history
automatically. Recheck actual refs immediately before any separately authorized publisher action.
There is no new provider behavior, publication grant, remote review/merge prerequisite or
implementation review layer. A requested plan PR is not a declaration of `review-layers`.
