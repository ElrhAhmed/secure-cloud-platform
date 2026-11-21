# Enterprise Secure Cloud Platform + Cloud SOC — Project State

> This file is the authoritative restart point for current project progress.
> Only implemented and verified work belongs under **Completed**.

## Current Position

- **Project:** Enterprise Secure Cloud Platform + Cloud SOC
- **Pillar:** BUILD
- **Week:** 2
- **Day:** 8
- **Architecture location:** AWS → DEV VPC → Routing / Internet edge
- **Current task:** Validate public-subnet Internet routing with a temporary EC2 workload
- **Status:** Day 8 in progress — routing configuration implemented; connectivity proof and cleanup still pending
- **Last updated:** 2026-11-19

## Completed

### Week 1 — Architecture before deployment

- [x] **Day 1 — Organization and project definition**
  - Atlas Technologies scenario and business requirements documented.
  - Project scope, success criteria, cost principles, and repository foundation established.
  - Evidence: `docs/business-requirements.md`.

- [x] **Day 2 — Cloud architecture fundamentals**
  - Target AWS architecture documented.
  - Internet-facing, private application, and private data layers identified.
  - Trust boundaries and traffic flow discussed.
  - Evidence: `docs/architecture.md`.

- [x] **Day 3 — Environment and governance model**
  - DEV / STAGING / PROD responsibilities and student-lab governance approach documented.
  - Naming/tagging concepts established.
  - Evidence: `docs/governance.md`.

- [x] **Day 4 — IAM design before implementation**
  - IAM responsibilities/access matrix created.
  - Human vs workload access and least-privilege concepts covered.
  - Evidence: `docs/iam-matrix.md`.

- [x] **Day 5 — Threat and failure thinking**
  - Cloud threats/misconfigurations and preventative/detective controls documented.
  - Evidence: `docs/threat-model.md`.

### Week 2 — Manual AWS networking

- [x] **Day 6 — AWS account security and cost controls**
  - Root MFA verified.
  - Root access keys reported as absent.
  - Separate routine IAM administrator identity with MFA verified.
  - Dedicated monthly project budget configured with 50%, 80%, and 100% alert thresholds.
  - Resource-tagging standard defined.
  - Safe teardown/dependency reasoning documented.
  - Evidence: `docs/day-06-account-security-cost-controls.md`.

- [x] **Day 7 — VPC and CIDR design**
  - Region selected: Paris (`eu-west-3`).
  - DEV VPC created with CIDR `10.10.0.0/16`.
  - Six subnets created across two Availability Zones:
    - `dev-public-a` — `10.10.1.0/24`
    - `dev-public-b` — `10.10.2.0/24`
    - `dev-app-a` — `10.10.11.0/24`
    - `dev-app-b` — `10.10.12.0/24`
    - `dev-data-a` — `10.10.21.0/24`
    - `dev-data-b` — `10.10.22.0/24`
  - DNS resolution and DNS hostnames reported enabled.
  - CIDR, subnet, AZ, public/private, routing, gateway, SG/NACL, and stateful/stateless concepts reviewed.
  - Evidence: `docs/day-07-vpc-cidr-design.md`.

## In Progress

### Day 8 — Routing and Internet access

- [x] Internet Gateway created and attached to the DEV VPC.
- [x] Public route table created.
- [x] Public route added: `0.0.0.0/0 → Internet Gateway`.
- [x] `dev-public-a` and `dev-public-b` associated with the public route table.
- [x] App/data subnets verified to remain without a direct Internet Gateway route.
- [x] NAT Gateway purpose, placement, outbound-only role, and cost implications studied.
- [x] Decision: defer NAT Gateway deployment until a specific test requires it.
- [x] Temporary EC2 routing-test instance launched in `dev-public-a` with public IPv4.
- [ ] Complete EC2 Instance Connect access using the regional managed prefix list.
- [ ] Run outbound Internet test (for example `curl -I https://aws.amazon.com`).
- [ ] Capture sanitized routing evidence.
- [ ] Remove temporary SSH rule.
- [ ] Terminate the temporary EC2 instance and verify cleanup.
- [ ] Create Day 8 documentation and commit evidence.

## Blockers

- No architecture blocker.
- Current technical issue: browser-based EC2 Instance Connect required correcting the SSH source from the user's IP to the regional EC2 Instance Connect managed prefix list.

## Latest Validation

- DEV VPC routing separation is implemented:
  - Public subnets use `10.10.0.0/16 → local` plus `0.0.0.0/0 → IGW`.
  - Private app/data subnets retain local-only VPC routing and no direct IGW route.
- Day 8 is **not complete** until workload-based Internet connectivity is proven and the temporary resource is cleaned up.

## Latest Evidence

- Account/IAM baseline screenshots reviewed.
- AWS Budget configuration screenshot reviewed.
- VPC resource map with six subnets across `eu-west-3a` and `eu-west-3b` reviewed.
- Route-table / Internet-Gateway configuration reviewed during Day 8.
- Temporary EC2 routing-test instance observed in Running state with public IPv4.

## Important Decisions

- AWS remains the primary deep implementation.
- Accelerated CDC adopted on 2026-11-19: use minimal console labs for familiarity, then build the real architecture with Terraform.
- Terraform now begins on Day 12 instead of Day 16.
- Public/private subnet behavior is defined by routing, not resource names.
- Security Groups are the primary workload-level network control; NACLs provide subnet-level stateless filtering.
- NAT Gateway will not be left running unnecessarily; deployment is deferred until required for a focused validation.
- Production-style architecture is documented while expensive services are deployed only temporarily where practical.
- AWS-native telemetry will be learned before any optional SIEM/Wazuh integration.
- AI support is conversational tutoring/review only; no autonomous AI-agent deployment or agent-security labs in project scope. Learner owns changes, evidence, and verification.

## Skills Practiced

- AWS root vs IAM administrative identity.
- MFA and blast-radius reasoning.
- Cost budgets and cloud cost guardrails.
- AWS tagging and teardown principles.
- IPv4/CIDR/subnet calculations.
- VPC and multi-AZ segmentation.
- Public vs private subnet reasoning.
- Route-table and default-route reasoning.
- Internet Gateway fundamentals.
- NAT Gateway architecture and cost reasoning.
- Security Group vs NACL.
- Stateful vs stateless filtering.
- Basic routing protocol awareness.
- Systematic connectivity troubleshooting.

## Current Architecture Status

| Layer | Status | Notes |
|---|---|---|
| Business requirements | Completed | Documented |
| Architecture design | Completed baseline | Will evolve with implementation |
| Governance/environment model | Completed baseline | DEV/STAGING/PROD strategy documented |
| IAM design | Completed baseline | Implementation occurs later |
| Account security/cost controls | Completed | Day 6 verified |
| VPC/subnets | Completed | Day 7 verified |
| Routing/Internet edge | In progress | Configuration done; workload test pending |
| Security Groups/access matrix | Not started | Day 9 |
| Compute workload | Not started | Combined with Security Groups on accelerated Day 9 |
| Data layer | Not started | Accelerated Day 10 |
| Storage/encryption | Not started | Accelerated Day 10 |
| IAM implementation | Not started | Accelerated Day 11 |
| Secrets/workload identity | Not started | Accelerated Day 11 |
| Load balancing/scaling test | Deferred | Build/validate later through Terraform if useful and cost-justified |
| Terraform | Not started | Begins accelerated Day 12 |
| Guardrails/IaC security | Not started | Begins accelerated Day 17 |
| Logging/monitoring | Not started | Later AWS phase |
| Cloud SOC | Not started | Dedicated detection/response phase later |
| Recovery | Not started | Later phase |
| OCI transfer | Not started | Optional/removable by project decision |

## Active AWS Resources / Cost Notes

Known active project resources:
- DEV VPC and six subnets.
- Internet Gateway.
- Public route table.
- Temporary EC2 routing-test instance.

Cost notes:
- No NAT Gateway deployed.
- No ALB or RDS deployed.
- The temporary EC2 instance and its public IPv4 must be terminated after Day 8 evidence is captured.
- Project budget monitoring is configured.

## Current Evidence / Documentation

- `docs/business-requirements.md`
- `docs/architecture.md`
- `docs/governance.md`
- `docs/iam-matrix.md`
- `docs/threat-model.md`
- `docs/day-06-account-security-cost-controls.md`
- `docs/day-07-vpc-cidr-design.md`
- `docs/project-notebook.md`
- `CDC.md` — accelerated authoritative execution roadmap

## Current Git Branch

`main`

## Current Security Findings / Lessons

- Broad SSH exposure (`0.0.0.0/0:22`) was identified during the Day 8 test and removed rather than accepted.
- Browser-based EC2 Instance Connect requires the appropriate regional service source/prefix-list path rather than assuming the connection originates from the user's own public IP.
- Routing availability and traffic authorization are separate concerns.

## Current Incident Exercises

None yet. Cloud SOC incident exercises occur later in the CDC.

## Next Step

Finish Day 8:

1. Save the EC2 Instance Connect managed-prefix-list SSH rule.
2. Connect to the temporary routing-test instance.
3. Prove outbound Internet connectivity.
4. Capture sanitized evidence.
5. Remove temporary SSH access.
6. Terminate the test EC2 instance and verify cleanup.
7. Document Day 8.
8. Begin accelerated Day 9 — Security Groups + one compute workload.
9. Then complete accelerated Days 10–11 (data/storage and IAM/secrets) before Terraform starts on Day 12.

## Progress Summary

- **CDC position:** Day 8 of accelerated roadmap
- **Fully verified days:** Days 1–7
- **Current day:** Day 8 in progress
- **Current pillar:** BUILD
- **Terraform:** starts accelerated Day 12
- **Cloud SOC:** later DETECT & RESPOND phase; not started yet

## Recent Learning Review — Terraform Preview (Conceptual Only)

- **Status:** Learning discussion only; no Terraform configuration deployed, no new AWS resource validated.
- Terraform `resource "aws_vpc" "dev"`: resource type versus Terraform-local resource name; AWS console Name requires a tag.
- Resource references such as `aws_vpc.dev.id` create implicit dependencies.
- VPC is created before subnets and an Internet Gateway that reference its ID; those sibling resources may be created in parallel after the VPC.
- A default route can reference an existing route table and Internet Gateway, so both must exist first.
- A public route table must be associated with its intended public subnets; merely creating a route table and IGW is insufficient.
- Direct EC2 IPv4 Internet access also depends on public IPv4 addressing, route table association, SG/NACL rules, and workload health.
- Learner correctly identified VPC/subnet dependencies and route-table/IGW route dependencies; predicted SG matters for EC2 access.
- **Next Terraform review question (optional):** In `aws_route_table_association.public_a`, why must both `aws_subnet.public_a` and `aws_route_table.public` exist first?
- **No advancement in CDC day or completion status** from these discussions.

## Restart Rule

At the beginning of a new session:

1. Read this file.
2. Read `CDC.md` (accelerated authoritative execution roadmap).
3. Confirm whether any temporary/billable AWS resources are still active.
4. Resume from the first unchecked item under **In Progress**.
5. Never mark a task completed without implementation and verification evidence.
