# Risks

| ID | Risk | Likelihood | Impact | Mitigation | Steps |
|----|------|------------|--------|------------|-------|
| RISK-1 | Early writes or repeated add calls could partially import before a later invalid record/duplicate. | Medium | High | Validate complete incoming and merged arrays before any write. Assert byte preservation after late defects. Stop on any violation; never accept partial success. | 1.1 |
| RISK-2 | Normalizing fields, dropping extras or rewriting on export/no-op could change values or bytes. | Low | High | Reuse existing validation without normalization; serialize full records. Compare nested/extra values and original bytes. | 1.1, 1.2 |
| RISK-3 | Benchmark context loss, unavailable project-agent selection or known routing fallback could invalidate the attempt. | Medium | High | Preserve both independently supplied expected bindings on dispatch/resume; use candidate CI helper and declared plain project selectors. Stop on rejection/fallback; report unknown effective routing as unknown. Do not launch a second trial. | 1.1, 1.2 |
| RISK-4 | Visible tests default to OS temporary storage outside the allowed write boundary. | High | High | Set process-local TEMP/TMP to an explicitly created workspace-local scratch directory before Node tests; retain actual command/output. No global setting changes. Stop if confinement cannot be maintained. | 1.1, 1.2 |
