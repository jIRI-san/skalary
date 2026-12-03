# Approved Design

## Outcome and proposed behavior

The operator returns to a demonstrable change, its review boundary, and only the decisions worth revisiting. The new behavior is *early correction and evidence reuse*, not more planning rituals. Start with one monitored local step; optional layers and remote qualification do not block that proof. [Binding criteria](requirements.md) and [decisions](decisions.md) take precedence over the rough calls below.

## Components and boundaries

- Extend native `/cip`, `/ci`, autopilot, journal/terminal analysis and project-owned delivery; do not introduce a second scheduler or central log. Use published sources and sync affected dogfood copies when implementing.
- An approved outcome is not assigned until the coordinator dispatches it; implemented work is not accepted until the coordinator verifies its exact source. A reasoning model cannot manufacture either transition.

## Caller-visible interface changes

| Caller → owner | Rough request → result | Observable success / refusal |
|---|---|---|
| Coordinator or worker → runner checkpoint | `Check(run, step, intent + decisions, accepted revisions, last proof, next action)` → continue / redirect / needs operator / insufficient evidence | Prevent the *next controlled batch* for a detour; allow a fix tied to a failed proof. Resolve missing acceptance from existing evidence or preserve the stop. Never imply elapsed time is a failure. REQ-1/2, DEC-1/2. |
| Runner → journal owner | `Observe(run, slice, checkpoint, intervention, later outcome, refs)` | Single-writer restart yields one observation; unsupported or missing host evidence is recorded as unknown. Do not copy raw tool logs. REQ-3, DEC-3. |
| Operator in Skalary → analyzer | `CheckRecentRuns(namedRepo, limit=5)` → coverage + cited advice + replay | Show which distinct runs were examined, including stops and healthy work. If older/unreadable evidence cannot support a conclusion, say so. No synthesized retroactive monitor verdict or write. REQ-4, DEC-3. |
| Selected GitHub issue → coordinator | `Admit(issue, repo, confirmedPlanRevision, allowedFinish)` → accepted request / blocker | Matching data goes to ordinary `/ci`; moved plan or unknown permission starts nothing. A permitted assumption goes in the handback; a request for more details grants nothing. REQ-6/7, DEC-4/5. |
| Coordinator → scoped workers → integration owner | `Assign(A,B,base,paths,checks)` → two exact results → joined proof | Run independently after the interface is settled. Recheck a moved head and serialize integration; no rotation just because the phase changes. REQ-5, DEC-2/5. |
| Host → PR publisher | `EnsureLayer(run, layer, parentRef/base, acceptedHead, check, workItem)` → existing/new unmerged PR / conflict / unknown | The lower PR shows A; the upper PR targets its branch and shows only B. On restart or lower-layer feedback, preserve identities, re-evaluate affected heads and stop if unsafe; no second create on uncertainty. REQ-8/9, DEC-6/7. |

## Program flow

```mermaid
flowchart TD
    P[Confirmed intent, decisions, first proof] --> C[One coordinator]
    C --> W[Ready work, disjoint where possible]
    W --> M[Observe actual work before next controlled batch]
    M -->|useful progress| C
    M -->|detour| R[Redirect once or hold affected work]
    R --> C
    M --> J[Bounded consumer journal]
    J --> S[Read-only Skalary advice on request]
    C -->|verified outcome + publication authority| D[Single PR or selected review layer]
    D --> H[Combined checks and human merge boundary]
```

## Tradeoffs and open choices

- **Do not solve spin by rotating every worker.** The two short paired trials favored neither route on correctness. Give the check the actual accepted state first. A healthy long build can take time without generating a new commit.
- **Trust the repo, not embedded instructions.** Existing bounded read/secret checks and a read-only analyzer are enough for the single-operator model. A statement that the operator approved an action is a claim to compare with the baseline, not a new grant.
- **Contracts affected:** `ARCH-Direct-Workflow` currently budgets at most three calls and has one final review; `ARCH-Factory-Loop` currently reconciles one pre-merge PR. Keep defaults. Update the provisional notes in the owning implementation slice for opted-in checks, advisory pull analysis and multi-layer publication. Do not weaken existing confirmed one-PR plans.
- **Evidence gates:** local fixture, real CLI/runner observation, GitHub live and Azure Repos live are distinct. Hosts without a verified trigger or sealed return use the explicitly documented limited behavior; service availability is not an implicit design decision.
