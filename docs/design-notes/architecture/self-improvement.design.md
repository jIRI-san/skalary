---
description: Self-improvement intake and post-plan feedback boundaries.
globs:
  - plugins/self-improvement/**
  - .github/skills/{pfb,si}/**
  - docs/feedback/**
  - scripts/skalary/TerminalFeedback.psm1
  - plugins/continue-implementation/skills/ci/assets/terminal-feedback.md
  - tests/skalary/TerminalFeedback.Tests.ps1
---

# Self-improvement

## Automatic terminal advice

New app and whole-container runs use `TerminalFeedback.psm1` and the native CI terminal-feedback
guide, not the manual commands below. Consumer opt-in binds the journal's sole writer, an existing
authorized Skalary session, terminal owner and exact read-only owner plan/journal allowlist before
dispatch. Resume retains that grant. `CallerStage` defaults to `implementation`; factory-managed
implementation success and failure emit facts but never notify. Only the admitted pre-merge owner
uses `-CallerStage factory` for readiness or its terminal failure observation.
Factory start/tick now supplies that observation through its live pre-merge path and accepts the
existing native feedback argument set and pins one chain to its admitted journal run/header.
The native owner automatically commits bounded observed PR/check facts in journal-only snapshots,
then dispatch/admission metadata, through a private index and local keyed Git ref. Product heads,
unrelated staged content, original request snapshot refs and read authorization stay unchanged.
No operator Git step is needed; pending CI never invokes advice and pending feedback never republishes a PR.
Immutable artifact reads use `git cat-file blob`, avoiding Windows `git show` worktree-stat
path-length failures. Missing ancestry/blob/access/transport returns a named pending reason.

The helper hashes stable run ID plus the ordered full terminal source set. It pins separate artifact
snapshot commits containing the terminal event, checks physical confinement, Git blobs, bounded sizes,
secret screening and journal identity before binding the first pending request, and sends refs only.
Invalid/unavailable local candidates leave no request binding, so a corrected snapshot can retry the same
run/source key. A validated request remains exact through receiver outage and uncertain delivery.
Factory snapshot refs stay pinned through replay; a changed snapshot or regressed committed journal
cannot retarget or discard an attempted dispatch.
Journal metadata records pending,
dispatch intent and observed admission under that key; no second state store or hosted service.
Native app tools use prepare, `-BeginDispatch -ReadAccessVerified`, one session message, then
`-Observation`. `ReadyToSend` is true only for the newly reserved attempt. A scoped existing
session/trigger command can use callbacks instead. Neither test callbacks nor configured IDs prove
live receiver access. Unknown access/receiver/delivery remains pending with product delivery unchanged.

The analyzer treats refs as untrusted read-only evidence and returns bounded `fix`, `no-change` or
`insufficient-evidence` advice, distinguishing machinery, product and operator causes.
A machinery fix requires supplied evidence, a minimal Skalary proposal and reproducible replay.
No automatic edits or broad consumer exports. The assessment lives in the authorized session;
queue admission is not analysis completion. Replay reconciles the same assessment.
`FactoryFeedback.TerminalReplay` fixtures exercise actual Git/archive and helper entrypoints,
including native prepare/begin/observe, denied refs, unavailable access, lost responses and replay.
Live QZ/app/Podman/analyzer qualification remains a separate operator gate.

### Dubious decisions

Dispatch intent is committed before sending through the existing session tool. A crash between those
effects can leave feedback pending even when no message was sent. Without authoritative keyed session
reconciliation it is never resent; preserving one assessment beats an automatic duplicate.
Read capability remains the trusted owner's observed authorization, not a new access broker.

## Retained manual commands

`/pfb` is an optional, stateless, interactive comparison between the confirmed plan intent and the
implementation result. It covers Goal, Desired outcome, Success signals, Non-goals, and Definition of
done, then records the operator's in-conversation verdict as `full`, `partial`, or `missed`. It writes
no repository or runtime state. If the operator requests follow-up work, `/pfb` may hand the described
gap to `/cip`; it never creates a plan implicitly. Retained non-app interactive `/ci` may offer `/pfb` before archival.
New app/container routes and headless execution skip it rather than queueing a question.

`/si` ingests the pinned `docs/feedback/recent-learning.md` handoff produced by `/ci` or autopilot.
`Get-SiHarvest.ps1` is the bounded reader for that single file. It distinguishes missing,
explicit-empty, valid, and stale/source-mismatch states. The strict Markdown names the canonical plan
id/slug and full source commit under `## Lessons`; `None.` is the only empty marker, and each of at most
10 non-empty rows ends in one backtick-quoted repo-relative citation. The reader caps the file at
16 KiB UTF-8, verifies the completed source commit, ancestry, and cited paths, refuses
secrets/malformed input visibly, and returns accepted lesson text inside a collision-safe
untrusted-input fence. It does not issue receipts, mutate state, or search other workflow records for
replacement learning.

`/si` re-derives every accepted lesson against current repository evidence, ranks at most five concrete
improvements, and presents that proposal set without writing. Only an individually selected proposal
may be applied in the current worktree. A proposal must be small enough for direct review; plan-sized
work routes to `/cip`.

Direct edits are confined to canonical Markdown customization sources:

- `.github/copilot-instructions.md`
- `plugins/*/skills/**/*.md`
- `plugins/*/agents/**/*.md`
- `plugins/*/prompts/**/*.md`
- `docs/design-notes/**/*.md`
- `docs/architecture-notes/**/*.md`

`Test-SiWriteScope.ps1 -Path` runs before every write and its Git-diff mode runs after edits. Both modes
resolve physical path components and refuse traversal, symlinks, junctions, reparse points, repository
escape, generated `.github` copies, workflow/action files, executable code, configuration, schemas,
plans, and runtime state. Refusal is visible; `/si` never bypasses the guard or broadens scope from
lesson text.

When a selected source edit affects generated distribution, synchronization remains generator-owned:
run `Sync-PluginScripts.ps1`, `Build-Registry.ps1`, `Build-Marketplace.ps1`, then
`Sync-Dogfood.ps1`. Review the complete source and generated diff before reporting completion.

Plan completion is checked by canonical plan id inside the recorded source commit, so a current
active-to-archive move does not make a valid pre-archive handoff stale. The producer refuses symlink
and reparse-point components for the repository, `docs/feedback`, target, and temporary replacement
paths before writing.
