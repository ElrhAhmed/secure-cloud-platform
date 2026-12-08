# ADR-011 — Terraform-first remaining implementation and reduced scope

Date: 2026-12-08. Status: accepted user direction; detailed CDC reconciliation pending.

## Decision
After the manual IAM/S3 lab, implement remaining infrastructure using Terraform, with CLI/console for verification and essential bootstrap. AWS only; remove OCI, CloudTrail and GuardDuty from remaining implementation per user request. Preserve historical documentation. No auto-apply.

## Trade-offs
CloudWatch and VPC Flow Logs do not replace API audit logs or managed threat detection. Do not claim actor attribution from these sources alone. Rework incident cases around available evidence, configuration comparisons and controlled tests. Preserve security/recovery learning and evidence requirements.

## Verification
Reviewed plans, deployed DEV, scoped authorization and connectivity tests, security scans, monitoring evidence, rebuild and cleanup. CDC detailed acceptance criteria must be reconciled explicitly before final release.
