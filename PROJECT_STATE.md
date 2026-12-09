# Enterprise Secure Cloud Platform + Cloud SOC — Project State

> This file is the authoritative restart point for current project progress.
> Only implemented and verified work belongs under **Completed**.

## Current Position

- **Project:** Enterprise Secure Cloud Platform + Cloud SOC
- **Pillar:** AUTOMATE
- **Week:** 3
- **Day:** 12 preparation (Days 9–10 acceptance gaps remain)
- **Architecture location:** Terraform → environment roots and modules
- **Current task:** Terraform repository scaffold and safe migration inventory
- **Status:** Days 1–8 complete; Days 9–10 practiced; Day 11 IAM/S3 real access validated, secrets deferred to Terraform; Terraform scaffold only
- **Last updated:** 2026-12-08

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

### Day 8 — Routing and Internet access (completed 2026-11-21)

- [x] Public route table and Internet Gateway routing configured.
- [x] Browser EC2 Instance Connect session established for temporary test EC2.
- [x] External HTTPS test returned `HTTP/2 200`.
- [x] Linux routing output captured; default gateway `10.10.1.1`.
- [x] Public/private route-table assignments confirmed by learner.
- [x] Temporary SSH access and EC2 cleanup confirmed by learner (no independent AWS API verification).
- [x] Day 8 documentation committed: `docs/day-08-routing-internet-access.md`.

## In Progress

- Day 10: learner-confirmed S3 upload, anonymous denial, encryption verification and authorized download; private data-path test evidence and Block Public Access settings pending. See `docs/day-10-private-data-s3.md`.
- Day 11: IAM/S3 workload access validated; secrets implementation and rotation deferred to Terraform. See `docs/day-11-iam-workload-identity.md`.
- Day 9: practiced SG reasoning and EC2 lab; exact test evidence and cleanup verification pending. See `docs/day-09-security-groups-compute.md`.


### Day 9 — Security Groups + one compute workload

- [ ] Derive focused SG rules from access requirements.
- [ ] Launch/reuse one small workload only after a cost check.
- [ ] Test an allowed and a denied/restricted flow.
- [ ] Compare Security Groups with NACLs.
- [ ] Capture evidence and clean up temporary compute.

## Blockers

- No known architecture blocker. Day 8 EC2 Instance Connect issue resolved in observed browser-terminal session.

## Latest Validation

- **2026-11-21, Day 8:** Temporary public EC2 responded to `curl -I --connect-timeout 10 https://aws.amazon.com` with `HTTP/2 200`.
- `ip route` showed Linux default gateway `10.10.1.1` via `ens5`, source `10.10.1.251`.
- EC2 screenshot showed Running and 3/3 checks passed; browser EC2 Instance Connect shell was used.
- Learner confirmed public subnet IGW route, public subnet associations and private local-only routing. Not independently rechecked through AWS API.
- Learner confirmed temporary SSH rule removed and temporary EC2/EBS/Elastic IP cleanup checked. Not independently verified via AWS API.

## Latest Evidence

- `docs/day-08-routing-internet-access.md` (user-supplied terminal results, screenshot observations, and explicit user-confirmed checks).
- Previous Day 1–7 documentation remains.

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
| Routing/Internet edge | Completed (learner-confirmed) | HTTP 200 observed, route assignments and cleanup reported |
| Security Groups/access matrix | In progress | Day 9 next lab |
| Compute workload | Practiced | Two instances reported stopped; current inventory unverified |
| Data layer | Practiced | Private path reasoning; test evidence pending |
| Storage/encryption | Practiced | Learner-confirmed S3 tests; settings evidence pending |
| IAM implementation | Manual lab validated | S3 read allowed, list denied |
| Secrets/workload identity | Partial | Workload identity validated; secrets pending |
| Load balancing/scaling test | Deferred | Build/validate later through Terraform if useful and cost-justified |
| Terraform | Scaffold only | No resources deployed from code |
| Guardrails/IaC security | Not started | Begins accelerated Day 17 |
| Logging/monitoring | Not started | Later AWS phase |
| Cloud SOC | Not started | Dedicated detection/response phase later |
| Recovery | Not started | Later phase |
| OCI transfer | Not started | Optional/removable by project decision |

## Active AWS Resources / Cost Notes

Retained according to the project record: DEV VPC, six subnets, Internet Gateway and route tables.

- Temporary Day 8 EC2 reported terminated by learner on 2026-11-21.
- Temporary SSH rule reported removed; residual EBS and Elastic IP resources checked by learner.
- **No independent live AWS inventory or billing verification was performed.** Check resource and cost dashboards again before Day 9 launch.
- No NAT Gateway, ALB or RDS recorded as deployed.

## Current Evidence / Documentation

- `docs/business-requirements.md`
- `docs/architecture.md`
- `docs/governance.md`
- `docs/iam-matrix.md`
- `docs/threat-model.md`
- `docs/day-06-account-security-cost-controls.md`
- `docs/day-07-vpc-cidr-design.md`
- `docs/day-08-routing-internet-access.md`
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

Inventory manual resources and check billing; verify local Terraform/AWS CLI/Git and temporary authentication; choose safe migration approach, then implement network module.

## Progress Summary

- **CDC position:** Day 12 preparation; Days 9–10 acceptance pending; Day 11 secrets deferred
- **Fully completed days:** Days 1–8; Day 8 based on observed connectivity and learner-confirmed routing/cleanup.
- **Current pillar:** AUTOMATE
- **Terraform:** accelerated Day 12
- **Cloud SOC:** later phase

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

## Retrospective evidence update — 2026-11-29

- `docs/day-09-security-groups-compute.md`
- `docs/day-10-private-data-s3.md`
- Two EC2 instances reported stopped and one small S3 object retained on 2026-11-21; live status unknown. No new AWS validation performed.
- Scope revision requested on 2026-11-27 (remove OCI, CloudTrail, GuardDuty) is not applied in this documentation commit.

## 2026-12-08 transition

- Repository scaffold created; no Terraform resources, scans or deployments claimed.
- Real Day 11 S3 download succeeded and ListObjectsV2 denied as assumed role `ec2reads3`. See lab document. EC2 stop not confirmed; inventory and cost review required.
- User requested Terraform-first, AWS-only implementation excluding OCI, CloudTrail and GuardDuty. ADR-011 records scope amendment; detailed CDC reconciliation remains pending. Existing historical documents preserved.

## 2026-12-09 — Terraform bootstrap implementation

- Learner reports manual infrastructure cleaned, Ubuntu/Bash, repository cloned and Terraform installed. AWS CLI login output confirmed non-root IAM user; provider plan and residual billing not verified.
- Bootstrap code authored: S3 encryption, versioning, ownership, public access block, TLS deny, deletion protection. No deployment or test claimed yet.
- CI updated to fmt/init/validate bootstrap only; security scanning and environment jobs pending. CI result not yet verified.
- Next: review account, cost, local init/validate and first plan; apply only after review. Separate state access roles and environment backend locking remain pending.
