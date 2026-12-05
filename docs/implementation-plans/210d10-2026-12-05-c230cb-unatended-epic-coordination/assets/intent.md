# Intent

Preliminary capture for the requested eighth epic child. Not confirmed implementation criteria.

## Goal

Add the `/unatended` skill to coordinate an epic while the operator is away,
using the current manual coordination workflow as the starting example.

## Desired outcome

Take over reporting from child sessions, make decisions within delegated authority,
retain a reviewable decision log, monitor periodically, and keep two ready plans
in flight when eligible work exists. After verified completion and with applicable
merge authority, merge finished work into `main`, synchronize other worktrees at
safe checkpoints, and start the next ready plan. Blocked work should not prevent
unrelated ready work from progressing.

### Selected operator wording and confirmed interpretation

- Source/date: Direct operator request, December 5, 2026, in the coordinating
  conversation for `210d10 — skalary-workflow-follow-ups`.
- Operator wording (command spelling retained):

  > we will add plan to the epic for implementation of the /unatended skill

  Supplied example:

  > i switched you to autopilot copilot mode, you will be coordinating work on this epic, your goal is to lead it as far as possible without my interaction. i will be away for several hours. inform subsessions that you are taking over, that they should report to you, and you will make decisions for them and log them so i can review them later. monitor state of the subsessions periodically. we want to have 2 plans in flight at the same moment, so you will observe when running plans are finished, then merge them to main, merge main back to worktrees and run the next plan. if plan is blocked on something, you can run the next plan which is ready for execution.

- Confirmed scope: Add this planning child to the epic. No implementation or
  changed execution authority is granted by adding the scaffold.
- Proposed interpretation: A thin coordinating skill over existing session,
  scheduling, planning, `/ci`, and integration owners; not another worker runtime.
  Two refers to active child plans, not a new per-plan worker limit.
- Pending interpretation: Whether a run records delegation and merge permission
  once upfront (reusing existing explicit authorization), or requests separate
  merge approval. The question was presented, but the operator was unavailable.
  No answer or default was accepted.

## Success signals

- Candidate observations for `/cip`: children report to the coordinator; two
  eligible plans progress concurrently; a blocked plan is replaced by ready
  independent work; consequential decisions and their reasons are reviewable.
- Completion is distinguished from idle activity. An authorized integration
  advances the intended main branch and synchronizes worktrees without discarding
  local changes or publishing unrelated work.
- Periodic monitoring resumes without duplicate dispatch or repeated uncertain
  Git/provider effects. Cadence, host support and terminal behavior need planning.

## Non-goals

- Replacing `/ci`, changing existing child criteria, or treating logged decisions
  as permission to complete human-only steps.
- A new orchestration service, approval system, credential flow, or state store
  merely to reproduce behavior already available through host tools.
- Implementing a canvas, changing model routing, deployment, or issue closure.

### Delegated discretion and deferred choices

- Authorized now: create the requested planning scaffold and capture its intent.
  Product criteria, interface promises and implementation admission remain pending.
- Deferred to the operator: the run delegation/merge policy in `assets/decisions.md`.
  Operator unavailability does not select a policy.
- Deferred to `/cip`: host capabilities, monitoring cadence and stop behavior,
  ownership takeover/resume, exact-source completion and integration evidence,
  worktree conflict handling, and any actual dependency on sibling changes.
- Existing active coordination keeps its separately granted authority. This new
  plan neither expands that authority nor stops independent admitted child work.

## Definition of done

- For this visit: a discoverable epic child with the request and unresolved choice
  preserved, still scaffolded and not admitted to execution.
- For a later implementation plan: confirmed intent, requirements, risks and
  decisions; native planning review and confirmation; focused acceptance covering
  takeover, scheduling, blockers, logging, integration and safe resume.
