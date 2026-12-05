# Intent

## Goal

Let an operator hand off a confirmed outcome and return to working, reviewable software, rather than a pile of activity to interpret. Catch detours while they are still cheap; learn from both useful and unnecessary interventions.

## Desired outcome

A coordinator keeps authorized work moving without routine questions. It redirects a worker or itself when the next action stops serving the outcome, preserves the reason, and hands back reviewable changes and decisions. Skalary can later assess recent runs in a named trusted repo and propose a small improvement.

### Selected operator wording and confirmed interpretation

- Skalary operator conversation, 2026-12-03. “we need to have a control, which constantly checks that the agent is not going haywire.” Interpretation: the runner triggers evidence checks during implementation, not just at phase close; continuous observation does not mean a model call for every command.
- “each such question needs to have option "I need more details"” and “inform operator about how well it aligns”. Interpretation: ask only about consequential decisions; explanation is never approval. Skalary issue #40 owns that product change.
- “check recent runs in klikety” and “we check a little, but since this is still single operator project on repos i trust, we want to keep things simple.” Interpretation: read bounded evidence as data; advise, do not edit.
- “work to completion and to take best effort independet decisions which i can revise when i am back.” Interpretation: delegate reversible choices within the approved criteria, not permission to change the goal or override a human gate.
- “phases which are not interferring with each other” and “neat series of PRs which can be reviewed easily.” Interpretation: parallelize independent outcomes; stack dependent review slices. A work split is not a request for a PR per worker.
- “we will continue on the current worktree, it will be lot of changes, but for now that is ok.” This plan lives here; it does not authorize publishing all local history. QZ and the issue-owned pilot keep their existing branches and gates.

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

- Demonstrate the monitored run, bounded on-demand advice, unattended handback, real parallel overlap and local layered-publication/replay behavior. Operator, 2026-12-05: "i will do some runs on other repos when i get to it." The GitHub and Azure two-PR trials are deferred beyond this plan, not passed. Record their exact restart conditions; no provider writes or QZ changes for closeout.
