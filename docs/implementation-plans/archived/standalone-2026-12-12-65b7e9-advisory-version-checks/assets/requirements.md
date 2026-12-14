# Requirements

| ID | Requirement | Acceptance Criteria | Phases/Steps | Operator priority |
|----|-------------|---------------------|--------------|-------------------|
| REQ-1 | Advisory version collection. | Known values remain recorded. Failed, missing, ambiguous or unfamiliar version responses are explicitly unavailable with a bounded reason and do not prevent an otherwise valid run. No fabricated value, automatic upgrade or silent recovery. `test:VersionAdvisory.Collection` | 1.1 | Must |
| REQ-2 | Version/fingerprint drift does not refuse execution or resume. | Host/CLI version, executable/native payload fingerprint, plugin revision and same-engine container image changes warn and continue after awareness. Preserve original journal header and append current observations; repeated open/read/resume works. `test:VersionAdvisory.Resume` | 1.1, 1.2 | Must |
| REQ-3 | Awareness once per run. | Interactive admission records explicit acknowledgment in existing owner records. Resume/later drift warn without asking again. Unattended admission records awareness before execution; workers do not prompt. Absent, dismissed or details-only responses are not acknowledgment and leave only admission pending, never a version-match requirement. Legacy runs obtain missing awareness once on resumed admission. `test:VersionAdvisory.Awareness` | 1.2 | Must |
| REQ-4 | Preserve non-version boundaries. | Missing required executable/resources, invalid roots/linked resources, damaged journals, writer/run/declaration changes, plan criteria drift, actual capability/model rejection, execution-mode/engine changes and failed functional/product-source acceptance remain blocking. Version warnings are not passing evidence. `test:VersionAdvisory.Boundaries` | 1.1, 1.2 | Must |
| REQ-5 | Consistent native delivery and guidance. | Canonical helpers and declared native bundles agree; affected CI/autopilot/unattended guidance and design/architecture/operator notes describe warnings, awareness and retained boundaries. Publisher consistency checks stay enforced. `test:VersionAdvisory.NativeParity` and `review:cr` | 2.1 | Must |

The operator confirmed all five requirements as Must on 2026-12-12. No optional omissions;
private implementation remains delegated.

REQ-2/REQ-4 container clarification: admission, recovery and acceptance retain the original
run/session/container declaration and exact source/criteria/scope/credential/capability authority.
Current environment observations do not replace it. Changed same-engine image selection warns
while resuming the original retained container/session; no automatic replacement or new-image
execution. A lost container requires separate existing admission. Prove warning-only continuation
and retained refusals in existing container fixtures under `test:VersionAdvisory.Resume` and
`test:VersionAdvisory.Boundaries`.
