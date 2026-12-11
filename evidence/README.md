# Verification record

| Check | Observed result |
|---|---|
| Repository and application | Terraform formatting, shell and Python syntax, repository links and sensitive-file checks passed. Four offline application tests passed. |
| Terraform local initialization | All four roots initialized with `-backend=false` and the cached, checksum-verified AWS provider. |
| Terraform provider validation and mocked plans | All four roots encountered `setsockopt: operation not permitted` when the provider tried to open its local RPC socket. Plan assertions did not execute. |
| Checkov | Executable unavailable locally and the dependency download could not reach PyPI from the sandbox. CI has no observed result. |
| Live Terraform verification | Pending operator deployment. Success and failure expectations are in the [acceptance guide](../docs/ACCEPTANCE_TESTS.md). |

## Earlier manual observations

- On 2026-11-21 the operator's manual EC2 routing exercise returned HTTP 200 from an external HTTPS endpoint and recorded the Linux subnet-router default gateway. This observation does not identify the effective VPC route on its own.
- In the 2026-11-29 manual S3 exercise, the operator recorded a successful read of a harmless fixture through an EC2 instance profile and AccessDenied for ListObjectsV2. The manual test host was on an unintended data-tier subnet. The Terraform design assigns the gateway explicitly to app route tables.

These observations concern the manual prototypes. Capture Terraform DEV evidence after executing each acceptance test. Record test ID, UTC time, expected and observed result and cleanup status. Publish only sanitized summaries, metrics or screenshots. Keep plans, state and raw identifiers in private storage.
