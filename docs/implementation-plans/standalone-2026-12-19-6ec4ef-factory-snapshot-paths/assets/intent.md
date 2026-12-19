# Intent

<!-- Captured during the /cip interview. Placeholder — replace before drafting. -->

## Goal

Let Qz's future local Pre-prod 1 builder use its root Dockerfile and `src/Qz/` without
moving files or building a Qz adapter in this change.

## Desired outcome

The native factory loop selects a build context inside the verified merge and passes the
immutable snapshot to the existing test builder.

### Selected operator wording and confirmed interpretation

- Source/date: Qz session handoff and direct operator selection in this Skalary session, 2026-12-19.
- Operator wording: "Add configurable snapshot paths to Skalary first"; "so i do not have any gh actions creadit and working with them is not point of this repo or excercise. so we keep everything local".
- Direct clarification: "we have no onboarder repos, so we can do the cleanest fix possible without trying to have bw compatibiilty. what would that be?"
- Selected direction: "One Git tree export (Recommended)" after review of the explicit-path, one-exporter design.
- Confirmed interpretation: the direct choice supersedes the handoff's omitted-field fallback for live test delivery. Built-in demos keep `application` explicitly. No old test-delivery checkpoint migration or checkout fallback.
- Scope/exception: publisher source only; disposable local Git and offline fixtures. No Qz changes, real delivery runtime, GitHub Actions, publication, push, or installed-copy edits.
- Needed outcome: root and confined subtree selection, pinned admission, merge-only files, unchanged builder binding. Git plumbing is delegated within these bounds.
- Confirmed planner-added precision: name the explicit field `testDelivery.buildContextPath`, use `.` and slash-separated Git-relative paths, and retain exact tracked bytes without Git checkout conversions. The operator assigned Must to all three criteria with no omission.

## Success signals

- The offline builder receives the committed Dockerfile and code from a real fixture merge; subtree
  selection omits siblings. Invalid paths and drift block before build.
- The `application` fixtures keep their outcome.

## Non-goals

- No new adapter, Qz recipe implementation, production behavior, hosted workflow, schema migration,
  plugin publication or live qualification. No changes to the human merge gate.

### Delegated discretion and deferred choices

- The implementor may select the local Git plumbing. If exact materialization or content-store reuse
  cannot be established within the existing owner/builder contract, stop for a scoped decision.

## Definition of done

- Confirmed criteria have focused local evidence and the affected native guides and interface notes
  describe the new live test-delivery input and unchanged builder output.
