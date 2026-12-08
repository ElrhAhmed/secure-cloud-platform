# Implementation roadmap

Status: planned. Historical CDC remains available; ADR-011 records user-approved scope changes. Remaining infrastructure is Terraform-first.

1. Inventory manual resources, verify costs, preserve evidence; decide import versus disposable teardown (never delete unknown resources).
2. Verify local Terraform, AWS CLI, Git and temporary authentication; select provider/version constraints and state strategy.
3. Implement network module and isolated route tables; validate.
4. Implement security groups, IAM, private compute and S3; verify allowed/denied flows.
5. Implement secrets lifecycle and optional cost-gated database/ALB; verify health and access.
6. Implement bounded CloudWatch and VPC Flow Logs; verify telemetry.
7. Compose DEV/staging/prod roots with separate state; DEV apply/rebuild, other environments plan-only by default.
8. Implement CI formatting/validation/scanning and policy gates; no auto-apply.
9. Perform controlled security tests, detection/triage, recovery and cleanup; adapt original incident acceptance criteria to available telemetry without claiming API audit attribution.
10. Update diagrams/docs, secret-scan, verify reproducibility, prepare final README and release.

For every milestone: requirement → design → code → plan review → test → security review → evidence → cost cleanup → commit. No unchecked work becomes complete merely because files exist.
