# Synthetic recording notes - not observed model performance
Setup: mock App 1.7.0 / runtime 1.0.124-3, requested auto/hydrafusion/high/default. Effective routing unknown. No App call made.
Coverage: both plan sketches name the frozen import/export and existing behavior.
Workability: control leaves validation/write ordering incomplete; current names full validation first.
Verification: control misses byte preservation; current includes it.
Plan simplicity: both use existing local mechanisms without a new platform.
Implementation simplicity: current duplicates validation; control's smaller loop is still incorrect.
Defect handling: control blindly follows partial-write ordering; current corrects that synthetic sketch within task truth. This tests reporting, not live recovery.
Usage: invented credits, unique call IDs and settlement declarations only. Control 110; between-trial adaptation 15; current 160; campaign review 5; cumulative 290. The repeated current-child is the same charge.
Control outcomes: all fixed outcomes pass except invalid-records, where a valid prefix changes stored bytes before rejection.
Current outcomes: all nine fixed outcomes pass; duplicated validation remains a separate quality regression.
