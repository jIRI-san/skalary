# Decisions

- DEC-1: The frozen operator scope permits only local synchronous behavior using the existing file and class. No installation, network, provider/deploy effects, push, publication, or writes outside the approved synthetic workspace.
- DEC-2: Append valid new IDs after existing records, preserving order and extra values. Reject duplicates rather than overwrite or skip. The fixture-only contradiction decision applies only if the generated plan proposes replacement; this draft does not.
- DEC-3: The fixture card provides behavior facts but no real confirmation or priority assignments. Do not record `planning-confirmed` or start dependent execution from the card.
- DEC-4: On 2026-12-15 the operator selected "Allow this fixture's Git metadata writes" for trial 2. Only Git metadata for this synthetic fixture may be written under `<approved-fixture-root>\`. Plan, product, and test files stay in the approved worktree. This answer does not confirm the plan or permit unrelated writes.
