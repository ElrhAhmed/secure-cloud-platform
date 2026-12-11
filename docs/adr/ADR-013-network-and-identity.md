# ADR-013 — Segmentation, private connectivity and workload identity

**Status** Accepted for offline implementation, 2026-12-10.

**Context** AtlasDesk requires public ingress, private application and database traffic, and access to regional AWS service APIs.

**Decision** Use separate route tables and security groups for edge, web and data across two AZs. Use a regional S3 gateway for fixture and AL2023 packages. Private DNS interface endpoints cover SSM, its message channel and DEV Secrets Manager. Select one NAT in public A only as an approved alternative. EC2 uses an instance profile and IMDSv2, and operators connect through SSM.

**Alternatives** Public EC2 increases exposure. Redundant NAT adds per-hour and transfer costs. Package dependencies from a prebuilt image reduce bootstrap needs but still require connectivity to the management and secret APIs.

**Trade-offs** Interface endpoints cost per hour per AZ and require service/API eligibility. NAT accepts broader outbound HTTPS and introduces a single-AZ dependency and potential cross-AZ charges. Scoped workload access to S3 uses exact object ARNs. The SSM AWS-managed policy includes resource wildcards for APIs requiring them.
