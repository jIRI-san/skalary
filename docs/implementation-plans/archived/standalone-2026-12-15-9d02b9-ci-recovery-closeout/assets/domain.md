# Domain Model

## Terms and meanings

- **History-only closeout:** an explicit terminal refused event about the ordinary attempt, not
  acceptance of its source or permission to resume.
- **Owner delivery:** the separately authorized catalog recovery already proved and committed.
- **Worker acceptance:** the existing exact-source/atomic-progress path; not created by this fix.

## Actors and boundaries

- The current original coordinator owns the catalog journal. A worker cannot write it.
- The journal owns confinement, identity and append validation; caller prose is not proof.
- The operator owns planning confirmation, execution admission and real permission gates.

## Interfaces and ownership

- Coordinator -> bounded journal operation -> history-only result.
- Coordinator -> ordinary resume -> existing refusal for an unaccepted completed step.
- Worker -> existing evidence/atomic commit -> parent source acceptance, unchanged.

## Invariants

- Old journal bytes remain an exact prefix; header and accepted integration history are unchanged.
- No history record becomes an active review result, dependency release or archive permission.
- Source packaging and fixture proof do not establish native loading or live model behavior.
