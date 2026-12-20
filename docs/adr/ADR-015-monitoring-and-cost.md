# ADR-015 — Monitoring, time limit and teardown

**Status** Accepted for offline implementation, 2026-12-10. Amended by [ADR-016](ADR-016-cloudtrail-management-events.md) for CloudTrail.

**Context** The short-lived Free Plan lab requires operational and security observations with measurable cleanup.

**Decision** Deliver VPC Flow Logs to a three-day group in DEV and use native metrics and six standard alarms. Keep application logs on the instance. Plan a DEV runtime under 24 hours with a $30 credit-consumption ceiling. Allow only the operator to create and destroy resources. Capture evidence, remove workloads, reconcile inventory and Billing, then consider retiring bootstrap separately.

**Alternatives** Longer log retention, remote app logs and alert delivery increase visibility and scope. GuardDuty was removed by ADR-011. CloudTrail management events were restored by ADR-016. RDS exports PostgreSQL and upgrade logs to log groups with the same retention as Flow Logs.

**Trade-offs** Network metadata gives limited attribution. CloudTrail attributes control-plane actions but not data-plane reads. Short retention and ephemeral hosts require timely evidence capture. Regional price and action eligibility are account-dependent and block execution if unconfirmed. The planning ceiling has no automatic enforcement.
