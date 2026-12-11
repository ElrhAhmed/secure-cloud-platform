# Incident and exercise worksheet

Status options are planned, in progress, resolved and verified. Worksheets start as planned. Record an observed timeline and attribution confidence only where supported.

| Stage | Record |
|---|---|
| Alert or finding | Incident ID, UTC time, trigger, operator, environment, initial severity |
| Triage | Account and scope confirmation, reproduction conditions, metric and hypothesis |
| Evidence | Sanitized artifact, UTC window and collection method |
| Timeline | Timestamp, observation, evidence reference and owner |
| Scope | Affected tiers, resources, identities, data and impact |
| Cause | Confirmed cause, contributing factors, untested hypotheses |
| Containment | Reviewed action, operator, time, safeguards and result |
| Remediation | Code or procedure change, review reference and rollback |
| Recovery | Verification commands, evidence, availability and cleanup |
| Prevention | Guardrail change, accountable owner and due date |

Planned exercises are S3 list denial, VPC SG reject, policy review, static misconfiguration review, controlled single target stop/recover and Terraform drift review. Use the [SOC detection matrix](../soc/README.md) and capture sanitized evidence under [incident evidence](../../evidence/README.md).
