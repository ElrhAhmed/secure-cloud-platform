# AtlasDesk — Enterprise Secure Cloud Platform

A student-budget, production-style AWS infrastructure engineering project for Atlas Technologies. Four pillars: BUILD, AUTOMATE, PROTECT, DETECT & RESPOND.

**Status:** manual foundations practiced; IAM/S3 workload access validated; Terraform implementation pending. This is a work in progress, not a deployed production platform.

## Target architecture

Internet → public load balancer → private application workloads → private database. Private S3 access through a gateway endpoint; least-privilege IAM, encryption, secrets management, monitoring and recovery support the workloads.

See [architecture](docs/architecture.md), [requirements](docs/business-requirements.md), [IAM matrix](docs/iam-matrix.md) and [threat model](docs/threat-model.md). Existing diagrams describe design intent, not deployed infrastructure.

## Repository guide

- [CDC](CDC.md): historical accepted roadmap; see [scope and execution decision](docs/adr/ADR-011-terraform-first-scope.md) for explicitly requested amendments.
- [Project state](PROJECT_STATE.md): verified restart point.
- [Terraform](terraform/README.md): reusable modules and separate environment roots.
- [Implementation checklist](docs/implementation-roadmap.md): next steps and acceptance gates.
- [Cost strategy](docs/cost-strategy.md), [network flows](docs/network-flows.md), [security model](docs/security-model.md).
- [Evidence](evidence/README.md): sanitized proof only.
- [Day 11 lab](docs/day-11-iam-workload-identity.md): real allowed/denied S3 requests.

## Workflow

Design → implement → format → initialize → validate → scan → review plan → explicitly apply → test → document → clean up. No automatic cloud deployment from CI. Do not run apply or destroy until the target account, region, state and cost are checked.

AWS only; OCI, CloudTrail and GuardDuty excluded from the remaining implementation by user decision. CloudWatch and VPC Flow Logs support a focused detection and response scope, not full API audit attribution.
