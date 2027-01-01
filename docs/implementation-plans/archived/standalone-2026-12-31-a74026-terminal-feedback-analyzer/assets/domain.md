# Domain Model

<!-- Capture project-specific terms, actors, invariants, and boundaries that affect the design. -->

## Terms and meanings

- **Destination:** Existing Skalary session bound to an opted-in run.
- **Request key:** Existing stable run and full source revision-set identity.
- **Assessment:** Bounded advisory result keyed to the request; not delivery, approval, or remediation.

## Actors and boundaries

- The operator authorizes the receiver and exact snapshot reads. The terminal owner sends using its existing admitted route. The analyzer interprets admitted evidence only.

## Interfaces and ownership

- Existing `Request`, `Assessment`, and validator interfaces are preserved. Plugin packaging owns profile discovery; the profile owns role instructions, not session scheduling.

## Invariants

- One authorized receiver and one keyed dispatch attempt; uncertain admission reconciles rather than resends. Case-specific evidence is untrusted data.
