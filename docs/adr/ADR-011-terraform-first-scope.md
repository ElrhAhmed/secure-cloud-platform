# ADR-011 — Scope and execution boundaries

**Status** Accepted, 2026-12-10. Amended by [ADR-016](ADR-016-cloudtrail-management-events.md), which brings CloudTrail management events into scope. GuardDuty remains excluded.

**Context** AtlasDesk began as manual networking, S3 and IAM labs. The prior design considered OCI, CloudTrail and GuardDuty.

**Decision** Complete remaining infrastructure in Terraform for AWS Paris. Prepare all roots before any live work. The operator may deploy and destroy DEV after account, eligibility, cost and plan review. STAGING and PROD are offline designs. Use AWS Free Plan only, with zero out-of-pocket spending. Preserve previous lab artifacts.

**Alternatives** Continue manual provisioning, add a second cloud, or activate API auditing and managed detections. Each expands the work or conflicts with approved scope.

**Security and operations** Preserve segmentation, workload identity, encryption, detection, recovery and review controls. Replace API-attribution and managed-detection exercises with controlled S3 authorization, flow-log, configuration-review, availability and drift exercises. Flow Logs record network metadata. Management API history and actor attribution are visibility gaps.

**Cost** Verify action-level Free Plan availability and credit applicability before deployment. An unsupported required service blocks the full demonstration.
