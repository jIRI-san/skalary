# Intent

## Goal

Let an operator hand off a confirmed outcome and return to working, reviewable software, rather than a pile of activity to interpret. Catch detours while they are still cheap; learn from both useful and unnecessary interventions.

## Desired outcome

A coordinator keeps authorized work moving without routine questions. It redirects a worker or itself when the next action stops serving the outcome, preserves the reason, and hands back reviewable changes and decisions. Skalary can later assess recent runs in a named trusted repo and propose a small improvement.

### Operator request summary and confirmed interpretation

- December 3 request summary: check ongoing work against the intended outcome during implementation. Continuous observation does not require a model call for every command.
- Consequential decisions must offer `I need more details` and explain alignment with intent. Explanation does not authorize action; issue #40 owns that workflow change.
- Inspect recent Klikety runs as bounded, read-only evidence. Keep controls proportional to a trusted single-operator repository.
- Delegate reversible choices within approved criteria without changing the goal or bypassing human gates.
- Run independent outcomes in parallel and stack dependent review slices. A work split does not authorize a PR per worker.
- Continue this plan in its existing worktree without publishing local history. QZ and the issue-owned pilot retain their branch and approval gates.

## Success signals

- Before an unrelated batch starts, the owner can show the decision it contradicts or the permitted demonstration it fails to advance. A relevant failing test is progress, not a stall.
- One request returns a recent-run assessment with evidence, a counterexample and a replay, or explains why the evidence is insufficient.
- A selected issue returns one reviewed, unmerged PR; a separately selected large plan returns incremental layer diffs, not a final aggregate diff to reread.

## Non-goals

- No new scheduler, always-on service, telemetry database, generic policy engine, secret broker, classifier, auto-merge, deployment, or automatic skill edit. No agent per phase by default. No general backlog selection, ADO work-item ingestion, cross-repository PR stack or retroactive split of this branch.
- Do not redo the `/cip` empty-pass optimization, vertical-first template, parallel scheduler, concise PR guidance or QZ token handoff. Do not retire the old tools or requalify the desktop kickoff here.

### Delegated discretion and deferred choices

- Use existing helpers and reversible local implementation choices. Record only assumptions that matter to an operator returning later (criterion, choice, rationale, consequence). The runner owns missing context it can reconstruct.
- The operator selects suitable live runs/targets, host permissions and any extra model budget at the named gates. Missing targets stay unqualified; local evidence does not grant live authority.

## Definition of done

- Demonstrate the monitored run, bounded on-demand advice, unattended handback, parallel overlap and local layered-publication/replay. The operator deferred the GitHub and Azure two-PR trials to later consumer runs; do not mark them passed. Record their exact restart conditions. No provider writes or QZ changes for closeout.
