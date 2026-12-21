# Verification record

| Check | Observed result |
|---|---|
| Repository and application | 2026-12-20: Terraform formatting, shell and Python syntax, repository links and sensitive-file checks passed. Four offline application tests passed. |
| Terraform local initialization | 2026-12-20: all four roots initialized with `-backend=false` and the checksum-verified AWS provider 6.75.0. |
| Terraform validation and mocked tests | 2026-12-20, Terraform 1.17.3: all four roots validated. Native tests passed: bootstrap 1, DEV 16, STAGING 3 and PROD 2, with no failures. |
| Checkov | 2026-12-20, Checkov 3.2.497: 166 passed, 0 failed, 58 skipped. Skips are justified in the [policy register](../policy/README.md). The first scan of `main` reported 24 failures. |
| Continuous integration | Recorded on the pull request for `fix/deploy-readiness`. |
| Read-only Terraform plans | 2026-12-20, non-root operator identity, nothing applied and no state or plan saved. Bootstrap: `Plan: 7 to add, 0 to change, 0 to destroy.` DEV in default endpoint mode with the trail enabled: `Plan: 81 to add, 0 to change, 0 to destroy.` No errors or warnings in either plan. |
| Read-only preflight | 2026-12-20: three Paris AZs available with `t3.micro` offered in each. The AL2023 x86_64 public-parameter AMI is available and marked free-tier eligible. PostgreSQL 16.11 to 16.16 are offered on `db.t4g.micro` with gp3. The S3 gateway and the SSM, SSM Messages and Secrets Manager endpoint services are available in all AZs. No existing CloudTrail trail and no name collisions with Terraform-managed roles, buckets, RDS instances or log groups. One leftover manual-lab S3 bucket is listed for pre-deploy cleanup. |
| Live Terraform verification | Pending operator deployment. Success and failure expectations are in the [acceptance guide](../docs/ACCEPTANCE_TESTS.md). |

## Earlier manual observations

- On 2026-11-21 the operator's manual EC2 routing exercise returned HTTP 200 from an external HTTPS endpoint and recorded the Linux subnet-router default gateway. This observation does not identify the effective VPC route on its own.
- In the 2026-11-29 manual S3 exercise, the operator recorded a successful read of a harmless fixture through an EC2 instance profile and AccessDenied for ListObjectsV2. The manual test host was on an unintended data-tier subnet. The Terraform design assigns the gateway explicitly to app route tables.

These observations concern the manual prototypes. Capture Terraform DEV evidence after executing each acceptance test. Record test ID, UTC time, expected and observed result and cleanup status. Publish only sanitized summaries, metrics or screenshots. Keep plans, state and raw identifiers in private storage.
