# Domain model

| Term | Meaning and owner |
|---|---|
| Consumer | Explicit repository owning configuration, runtime commands, acceptance and signal interpretation |
| Factory owner | Existing local lifecycle/checkpoint/lock owner; not a new orchestrator |
| Integration | Consumer-owned command implementing the existing domain/action/operation JSON boundary |
| Runtime target | Explicit Podman connection or local runtime, machine when applicable, rootless/rootful identity and application resources; or Kubernetes context/namespace/Deployment |
| Artifact identity | Merge-derived application snapshot digest plus its verified immutable image identity; these are different digests |
| Deployment identity | Runtime resources created/adopted for one durable operation and artifact in one test target |
| Acceptance | Consumer-defined functional result measured against that deployed artifact |
| Observation | Bounded, instance-correlated runtime/log evidence with explicit coverage and signal interpretation |
| Qualification | Observed proof for a named environment; offline fixtures and real Podman do not qualify QZ or Kubernetes |
| Test-accepted | Terminal success for this new path only; not production-ready, published or delivered to QZ |
