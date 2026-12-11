# ADR-015 — Monitoring, time limit and teardown

**Status** Accepted for offline implementation, 2026-12-10.

**Context** The short-lived Free Plan lab requires operational and security observations with measurable cleanup.

**Decision** Deliver VPC Flow Logs to a three-day group in DEV and use native metrics and six standard alarms. Keep application logs on the instance. Plan a DEV runtime under 24 hours with a $30 credit-consumption ceiling. Allow only the operator to create and destroy resources. Capture evidence, remove workloads, reconcile inventory and Billing, then consider retiring bootstrap separately.

**Alternatives** Longer log retention, remote app logs and alert delivery increase visibility and scope. CloudTrail and GuardDuty were specifically removed by ADR-011.

**Trade-offs** Network metadata gives limited attribution. Short retention and ephemeral hosts require timely evidence capture. Regional price and action eligibility are account-dependent and block execution if unconfirmed. The planning ceiling has no automatic enforcement.
