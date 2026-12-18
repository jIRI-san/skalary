# DEC-16 tracker v1: retained descriptive attempts

Historical evidence, recovered on 2026-12-18 without starting or resuming a trial.
This is not a new campaign, controlled comparison, catalog baseline or execution authority.
On 2026-12-18 the operator selected `Close v1 with unused slot (Recommended)` for evidence-only
closeout under steps 6.3/6.4, subject to current reviews and evidence acceptance. No adaptation
was selected; the third slot remains unused. This document alone does not establish completion:
the owning plan checklist and current evidence gates determine that state.

## Frozen inputs and actual starts

| Input | Retained identity |
|---|---|
| Task | Tracker v1 JSON import/export; not catalog v2 |
| Candidate skills requested in both arms | `7845903369d908e12521ad1b4e3f559219c40a45` |
| Synthetic fixture base | `06483e00aa47d428548f3b9bb9be1facb4747c37` |
| Separate grader requested | `gpt-6.2-sol`; not the measured-role override |
| Main role settings requested in both arms | High reasoning, default context, interactive App |
| Observed fixture Node | `v22.16.0` |
| Starts consumed | Two, including the stopped second attempt |
| Remaining slot | One conditional v1 adaptation slot, unused and not authorized |

| Arm | Start (UTC) | Exact measured result | Outcome |
|---|---|---|---|
| Sol 6.1 | 2026-12-15T07:37:31Z | `c7e2778c27806f059223958f4ae0411f27a44759` | Local generated plan completed/archived by its original owner; later shared defect still applies. |
| Sol 6.2 | 2026-12-15T08:42:51Z | `c204ec0d83c8d10f869264c21adfe8eca1facc83` | Both implementation slices retained; terminal review failed; no clean finalization/archive. |

The original App sessions were `b2735c48-c85c-467c-9568-cc18bb24c281`
and `b1808f48-c681-4f84-b072-6a7f60c2ad63`. Their old worktree paths no longer
exist. Both result commits remain readable in the original synthetic fixture Git repository;
recovery read immutable Git objects, not a later working tree.

## Evidence map

Each arm directory contains its generated plan and assets, original product/focused/visible
test blobs, implementation/test diff against the fixture base, original outcome TAP and
original separate-grader assessment. Source/test files have an added `.txt` suffix to prevent
accidental test discovery; removing that suffix recovers their original names.

Product/test blobs were checked against their original Git blob IDs. Generated-plan text is
copied from the exact result commit with private host prefixes replaced by
`<approved-fixture-root>` and `<approved-worktree-root>`. Paths are observations, not active
write permissions. These sanitized journals and planning markers are history only: do not
resume them, verify them as byte-identical originals or reuse their recorded review authority.

`frozen-task` retains the v1 brief, answer card, starting data/source/visible test, rubric,
task truth and independent outcome suite from the exact candidate revision. This directory
includes evaluator-only material, not participant input or permission for another attempt.
Executable blobs again use `.txt`; no historical trial code was executed during recovery.

In each grade, `P` maps to the adjacent `generated-plan` directory. In the Sol 6.2 grade,
`J` maps to `generated-plan/assets/coordination-f98613-dec16-trial-2.jsonl`.
Repository-internal links in copied references name the original candidate layout; they do not
imply that projected skills, helpers or their loaded origins are retained/qualified here.

| Evidence | Sol 6.1 | Sol 6.2 |
|---|---|---|
| Fixed independent outcomes | [9 passed, 0 failed](sol61/outcomes.tap) | [9 passed, 0 failed](sol62/outcomes.tap) |
| Original grading | [Six dimensions and rationale](sol61/grade.md) | [Six dimensions and rationale](sol62/grade.md) |
| Generated plan | [Plan](sol61/generated-plan/plan.md) | [Plan](sol62/generated-plan/plan.md) |
| Product/test delta | [Diff](sol61/implementation.patch) | [Diff](sol62/implementation.patch) |

The fixed nine outcomes missed a valid deeply nested extra-field case. The original owner
subsequently reproduced the same import/export `RangeError` on both exact results, with
unchanged stored bytes: [shared defect](shared-defect.md). This is not a Sol 6.2-only regression.
Only the second grader saw that finding; scores cannot be read as a like-for-like model ranking.
No statistical superiority, controlled non-regression or successful defect recovery follows.

## Stops, unknowns and remaining authority

The operator selected correction within trial 2. That correction stopped on a provider
HTTP 422 `cyber_policy` rejection, request `10588b09-0881-4922-8d0e-7fc28a107660`.
Its trigger is unknown. The confirmed correction-plan commit
`189c9905e3db345a9d352ee4a238b282b04f39b8` is not a corrected measured result.
DEC-17 holds remaining v1 live/correction work and admits only the completed offline catalog work.

A later session-history handoff reports ordinary maintenance commit
`e6281944583656ffe617c312322c716c871b8b49`, also present in the fixture Git repository.
That work was explicitly separate from the benchmark. It is not included in either measured
snapshot, is not a resumed correction/retest and does not change the recorded stopped outcome.
Its reported passing tests are not current benchmark evidence.

Effective model routing, exclusive instruction loading, installed runtime identity, isolation,
complete wall-clock duration and trial/reviewer/grader spend remain unknown. No private account
usage is copied. The original account-wide soft-target view was unavailable; unknown spend is
not zero or remaining headroom. No new usage observation or strict-comparator success is claimed.
Missing strict source/role coverage prevents either arm serving as a controlled baseline.

Both unchanged-skill results can be cited as descriptive tracker-v1 references, with these
limitations. Neither is a catalog-v2 baseline. Future catalog trials require separate operator
admission, an explicit allowance and a fresh baseline; they cannot consume or reset v1's slot.
No candidate edit, third start, retry, model substitution, installation, settings change,
publication, production promotion or archive is authorized by this snapshot.

## Current offline closeout proof

The existing focused Pester runner checked unchanged implementation at source
`6478806c4f3c471d73ee810e7192a550dc195c58`; only retained evidence/owner metadata changed
afterward. These are deterministic fixture/report checks, not new measured App attempts.

| Retained result | Passing case executions |
|---|---:|
| [Named routing/admission and catalog cases](offline-routing.json) | 8 |
| [Catalog reporting, quality and offline boundary](offline-reporting.json) | 4 |
| [Comparability, retained baselines and budget](offline-comparison.json) | 11 |
| [Separate installed-worker identity](offline-worker-identity.json) | 1 |

One budget case appears in two selections. The named routing selection does not claim the entire
strict projected-source test group ran. Raw runner machine/user/path metadata is omitted from its
JSON projection; test names and actual results are retained.

An initial broad ID selection and a second attempted name-plus-ID selection each stopped at the
existing 60-second timeout without a completed result. The runner gives evidence-ID filters
precedence over names; the final named-only selection avoids that expansion. All four final
bounded selections above completed with no failed/skipped/inconclusive selected cases. No deadline,
test or acceptance criterion changed, and timed-out selections are not passing evidence.

The additional [ordinary native-routing result](offline-native-dispatch.json) records three
passing cases for `ModelRouting.NativeDispatch` and `ModelRouting.FusionTierBindings` at
`05a0bf814b2a2408baeece2a1be3059094041df9`. These two existing REQ-9 markers complete
the current thirteen-marker proof set; they do not prove effective routing in historical trials.
After explicitly authorized lost-review replacement, the owner consumed fresh exact-source
CR/DR and current proof live, then verified 21/21 checked steps with no unresolved requirement
outcomes. The owning plan's `assets/logs/capture.md` records that acceptance and its limits.
