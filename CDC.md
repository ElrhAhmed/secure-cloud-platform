# Enterprise Secure Cloud Platform + Cloud SOC — Accelerated CDC

> **Status:** Accepted execution-plan revision
> **Date:** 2026-11-19
> **Reason:** Reduce repetitive manual console work while preserving architecture, security, Terraform, verification, and Cloud SOC learning outcomes.
>
> **Execution rule:** Use the AWS console to understand and verify each important concept once with a minimal lab. Build the production-style architecture primarily with Terraform.

## 1. Mission

Design, provision, secure, monitor, investigate, recover, and document a production-style AWS cloud platform for Atlas Technologies.

The project still follows four pillars:

1. **BUILD**
2. **AUTOMATE**
3. **PROTECT**
4. **DETECT & RESPOND**

AWS remains the primary implementation. OCI remains optional as a later concept-transfer exercise unless explicitly removed.

## 2. Accelerated learning rule

For important concepts:

```text
BUSINESS / SECURITY PROBLEM
        ↓
CLOUD-INDEPENDENT CONCEPT
        ↓
ARCHITECTURE LOCATION
        ↓
MINIMUM CONSOLE LAB
        ↓
VERIFY EXPECTED BEHAVIOR
        ↓
SECURITY / COST REVIEW
        ↓
TEARDOWN TEMPORARY RESOURCES
        ↓
IMPLEMENT THE REAL DESIGN WITH TERRAFORM
```

The console is used for familiarity and controlled experiments, not for manually building every final resource.

A manual lab is complete when the learner can explain:

- why the resource/control exists;
- where it sits in the architecture;
- expected traffic/permission behavior;
- one success test;
- one failure/deny test where relevant;
- major security risk;
- cost/cleanup implications.

## 2A. AI-assisted learning and engineering policy

**AI in this project means conversational assistance (for example, ChatGPT), not autonomous agents controlling AWS.** AI-agent deployment, agent frameworks, agent identities, and agent-specific security labs are **not required deliverables**.

**Human ownership:** The learner defines the business/security requirements, predicts outcomes, makes architecture and cost decisions, understands the code, reviews each Terraform plan, explicitly executes changes, validates the outcome, investigates evidence, and approves remediation. ChatGPT acts as a technical tutor, reviewer, hypothesis generator, and documentation aid; it does not replace independent engineering judgment.

For meaningful labs, follow this loop:

1. Explain the requirement, architecture location, and expected security behavior.
2. Learner proposes a design or predicts routing/IAM/Terraform results **before** consulting an AI-generated solution when practical.
3. Use ChatGPT for focused teaching, progressive hints, code review, and alternative approaches.
4. Learner implements the smallest test, inspects outputs, and independently verifies success/failure.
5. Record sanitized evidence, security/cost review, teardown, and a short mastery check.

**Guardrails for AI assistance:**
- Never paste credentials, secrets, raw Terraform state, or unnecessary sensitive cloud logs into chat.
- Treat AI-suggested Terraform, IAM, commands, detections, and incident conclusions as **unverified until tested**.
- Do not blindly apply plans or copy large blocks without explaining their purpose and dependencies.
- Do not claim completion because ChatGPT generated code, a checklist, or an incident narrative.
- Use AI to accelerate learning and review, not to outsource architectural responsibility.

**Phase-specific applications:**
- **Console labs (Days 8–11):** predict traffic/permissions and use ChatGPT to challenge explanations.
- **Terraform (Days 12–16):** use ChatGPT for small examples, review, troubleshooting; learner owns plan/apply and tests.
- **Security (Days 17–20):** use ChatGPT to help interpret scan findings; verify with tooling and behavior.
- **Cloud SOC (Days 21–26):** use ChatGPT for investigation hypotheses or report editing; conclusions must cite actual telemetry.
- **Recovery (Days 27–30):** ChatGPT can review recovery procedure; learner performs and verifies the drill.

This policy clarifies how the existing CDC is taught; it **does not change the current day numbering, milestone requirements, or scope of hands-on Cloud SOC exercises**.

## 3. What does not change

The accelerated roadmap does **not** remove these outcomes:

- secure AWS networking;
- least-privilege IAM;
- private data architecture;
- storage/encryption;
- secrets/workload identity;
- modular Terraform;
- Terraform plan/apply/destroy/rebuild;
- IaC security scanning;
- preventative guardrails;
- CloudTrail / CloudWatch / VPC Flow Logs where practical;
- controlled incident investigations;
- recovery/rebuild;
- FinOps;
- evidence and documentation.

Cloud SOC exercises remain hands-on and are not reduced to theory.

# 4. Accelerated Execution Roadmap

## Phase A — Architecture and AWS foundations

### Days 1–7 — Completed baseline

Days 1–7 retain their original scope and evidence:

- Day 1 — Organization/business requirements
- Day 2 — Target architecture
- Day 3 — Environment/governance model
- Day 4 — IAM design
- Day 5 — Threat/failure thinking
- Day 6 — Account security and cost controls
- Day 7 — VPC/CIDR/subnet design

### Day 8 — Finish routing and Internet-access proof

**Goal:** prove routing behavior once and close the manual networking foundation.

- [x] Internet Gateway attached.
- [x] Public route table created.
- [x] Public subnets associated.
- [x] NAT Gateway purpose/cost understood and deployment deferred.
- [ ] Complete temporary EC2 connectivity test.
- [ ] Prove outbound Internet access.
- [ ] Capture sanitized evidence.
- [ ] Remove temporary SSH access.
- [ ] Terminate temporary EC2 and verify cleanup.
- [ ] Document Day 8.

**Acceptance:** learner can explain what makes a subnet public/private and distinguish routing from firewall authorization.

## Phase B — Minimum viable console labs

### Day 9 — Security Groups + one compute workload

**Business problem:** users/services need only the minimum required network access.

**Console lab:**

- [ ] Launch/reuse one small EC2 workload.
- [ ] Create a focused Security Group.
- [ ] Test one allowed flow.
- [ ] Test one denied/restricted flow.
- [ ] Compare Security Groups with NACLs conceptually.
- [ ] Deploy a minimal HTTP service if useful for testing.
- [ ] Tear down temporary compute after evidence.

**Do not manually build the final SG topology yet.**

**Acceptance:** learner can derive an SG rule from a traffic requirement and troubleshoot route vs SG vs application failures.

### Day 10 — Private data + S3/storage security

**Business problem:** application data must not be directly exposed to the Internet.

**Minimum labs:**

- [ ] Design the private database path: App → DB only.
- [ ] Simulate/test the required DB connectivity pattern without requiring persistent RDS.
- [ ] Explain why DB public accessibility should be disabled.
- [ ] Create one S3 bucket/use case.
- [ ] Verify Block Public Access.
- [ ] Verify encryption.
- [ ] Test an allowed storage action and, where practical, a denied/public action.
- [ ] Clean up temporary resources.

**Acceptance:** learner can explain private data placement, allowed application-to-data flow, and storage exposure controls.

### Day 11 — IAM + secrets/workload identity

**Business problem:** humans and workloads need permissions without broad or hardcoded credentials.

**Minimum labs:**

- [ ] Create one focused IAM role/policy.
- [ ] Test one required allowed operation.
- [ ] Test one unnecessary denied operation.
- [ ] Explain principal/action/resource/condition.
- [ ] Store one test secret using an appropriate AWS secrets mechanism where cost/practicality allows.
- [ ] Access the secret using a role/workload-identity pattern rather than hardcoded credentials.
- [ ] Rotate/change the test secret and verify behavior.
- [ ] Clean up temporary resources.

**Acceptance:** learner can explain least privilege, role-based temporary credentials, and why secrets must not be committed.

## Phase C — Terraform becomes the primary build mechanism

### Day 12 — Terraform foundation

- [ ] Configure Terraform securely for AWS.
- [ ] Learn provider, resource, data source, variable, output, dependency, and state concepts.
- [ ] Run `fmt`, `validate`, `plan`, `apply`, and `destroy` deliberately.
- [ ] Create one simple learning resource.
- [ ] Inspect the plan before apply.
- [ ] Confirm state/secrets are excluded from Git.

**Evidence:** first reproducible Terraform commit.

### Day 13 — Terraform network module

Build the real network from code:

- [ ] VPC.
- [ ] Public/app/data subnet structure.
- [ ] Route tables.
- [ ] Internet Gateway.
- [ ] Security components required by the architecture.
- [ ] Variables and outputs.
- [ ] Destroy/recreate network.
- [ ] Compare deployment with architecture diagram.

**Acceptance:** network is reproducible without console memory.

### Day 14 — Terraform compute + data/storage

- [ ] Add compute/workload module.
- [ ] Add storage/data resources appropriate to budget.
- [ ] Encode private placement.
- [ ] Encode SG relationships.
- [ ] Use variables/outputs rather than copy/paste.
- [ ] Validate dependencies and expected traffic paths.

### Day 15 — Terraform IAM + secrets + logging foundations

- [ ] Add reusable IAM elements.
- [ ] Add workload roles.
- [ ] Add safe secret references/patterns without committing values.
- [ ] Add audit/logging resources appropriate to budget.
- [ ] Review generated permissions before apply.

### Day 16 — Environment separation + full DEV rebuild

- [ ] Create `dev`, `staging`, and `prod` configuration structure.
- [ ] Keep environment differences configurable.
- [ ] Deploy DEV from Terraform.
- [ ] Plan STAGING/PROD without leaving all environments running.
- [ ] Destroy meaningful DEV infrastructure.
- [ ] Rebuild DEV from Terraform.
- [ ] Validate networking, compute, IAM, and storage after rebuild.

**Milestone:** the real architecture is now IaC-driven.

## Phase D — Protect: IaC security and guardrails

### Day 17 — Terraform security scanning

- [ ] Add Checkov and/or Trivy.
- [ ] Scan Terraform.
- [ ] Prioritize findings.
- [ ] Fix genuine high-risk findings.
- [ ] Document accepted/not-applicable findings.
- [ ] Re-scan.

### Day 18 — Public exposure misconfiguration lab

- [ ] Introduce one isolated insecure network/storage configuration.
- [ ] Detect it with scan/manual review.
- [ ] Explain business risk.
- [ ] Fix it.
- [ ] Re-scan.
- [ ] Record insecure → detected → remediated evidence.

### Day 19 — Excessive IAM misconfiguration lab

- [ ] Introduce controlled excessive test permission.
- [ ] Explain blast radius.
- [ ] Reduce permission.
- [ ] Verify required action succeeds.
- [ ] Verify unnecessary action is denied.

### Day 20 — Guardrails + security review

- [ ] Define at least five unacceptable patterns:
  - broad SSH/RDP;
  - public database;
  - public sensitive storage;
  - missing encryption where required;
  - wildcard/excessive IAM;
  - logging disabled where relevant.
- [ ] Implement automated checks where practical.
- [ ] Confirm insecure Terraform can fail checks.
- [ ] Review architecture drift, IAM, networking, data, secrets, and encryption.
- [ ] Update threat model.

## Phase E — Detect & Respond: AWS observability and Cloud SOC

### Day 21 — CloudTrail and auditability

- [ ] Verify AWS API/audit visibility.
- [ ] Perform controlled infrastructure/IAM changes.
- [ ] Locate corresponding CloudTrail events.
- [ ] Identify actor, action, source, time, resource, and result.
- [ ] Create initial telemetry map.

### Day 22 — CloudWatch + network visibility

- [ ] Configure useful CloudWatch logs/metrics/alarms.
- [ ] Enable/test VPC Flow Logs where cost/practicality allows.
- [ ] Generate controlled operational/network events.
- [ ] Interpret the evidence.
- [ ] Document what each telemetry source can and cannot prove.

### Day 23 — Security-service trial and detection use cases

**Cost check required before enabling paid/trial services.**

- [ ] Review current GuardDuty/Security Hub/Config pricing/trial status.
- [ ] Enable only services we are ready to investigate.
- [ ] Define at least eight cloud detection use cases.
- [ ] Build reusable triage checklist.
- [ ] Review/remediate at least one meaningful finding if available.

### Day 24 — Incident labs: identity + public exposure

#### Incident A — Suspicious IAM / credential activity

- [ ] Generate safe suspicious IAM/API activity.
- [ ] Investigate with CloudTrail.
- [ ] Build timeline.
- [ ] Determine blast radius.
- [ ] Contain/remediate.
- [ ] Define prevention improvement.

#### Incident B — Public/insecure resource configuration

- [ ] Make a controlled insecure storage/network change.
- [ ] Detect/discover it.
- [ ] Determine who/what/when.
- [ ] Remediate.
- [ ] Feed prevention into Terraform/guardrails.

### Day 25 — Incident labs: network + defense tampering + privilege

#### Incident C — Unusual network activity

- [ ] Generate safe traffic against owned workloads.
- [ ] Investigate source/destination/port/outcome.
- [ ] Decide whether traffic should have been allowed.

#### Incident D — Security control modified/disabled

- [ ] Perform controlled logging/security configuration change.
- [ ] Identify event in audit logs.
- [ ] Restore control.
- [ ] Define a detection idea.

#### Incident E — Excessive privilege

- [ ] Introduce controlled excessive permission.
- [ ] Identify affected principal/change.
- [ ] Reduce privilege.
- [ ] Verify required access remains functional.

**Milestone:** at least five controlled incident scenarios investigated.

### Day 26 — SOC artifacts and capstone

- [ ] Finish `docs/soc/telemetry-map.md`.
- [ ] Finish `docs/soc/detection-use-cases.md`.
- [ ] Finish `docs/soc/triage-checklist.md`.
- [ ] Create/finalize five incident-response runbooks.
- [ ] Ensure at least two incidents have chronological timelines.
- [ ] Implement at least one post-incident Terraform/IAM/guardrail improvement.
- [ ] Demo one end-to-end suspicious change:
  generation → detection → triage → evidence → remediation → prevention.

## Phase F — Reliability, recovery, FinOps

### Day 27 — Failure + recovery

- [ ] Stop/terminate a disposable workload.
- [ ] Observe impact.
- [ ] Recover/recreate via Terraform.
- [ ] Explain production HA differences.
- [ ] Record failure/recovery timeline.

### Day 28 — Backup + restore

- [ ] Define RPO/RTO expectations.
- [ ] Create one safe backup/restore experiment.
- [ ] Modify/delete disposable test data.
- [ ] Restore.
- [ ] Verify correctness.

### Day 29 — Disaster rebuild drill

- [ ] Destroy a meaningful DEV environment.
- [ ] Recreate it from Terraform.
- [ ] Run post-rebuild validation.
- [ ] Confirm project no longer depends on remembered console steps.

### Day 30 — FinOps + AWS platform finalization

- [ ] Review spend/credits.
- [ ] Delete unused resources.
- [ ] Review public IP, NAT, load balancer, DB, storage, and log-cost risks.
- [ ] Update architecture/IAM/network-flow docs.
- [ ] Produce AWS platform v1.0 technical summary.
- [ ] Confirm repository is understandable by another engineer.

## Phase G — Optional OCI concept transfer

OCI is now **optional** and does not block completion of the AWS + Cloud SOC project.

### Day 31 — OCI architecture mapping

- [ ] Map VPC → VCN.
- [ ] Map Security Groups → NSGs.
- [ ] Map IAM/governance → OCI policies/compartments.
- [ ] Map CloudTrail/security telemetry → OCI equivalents.
- [ ] Draw OCI architecture.

### Day 32 — Small OCI network/compute lab

- [ ] Build only enough OCI networking/compute to prove concept transfer.
- [ ] Test access.
- [ ] Clean up.

### Day 33 — OCI Terraform transfer

- [ ] Configure OCI Terraform provider.
- [ ] Reproduce selected foundational resources.
- [ ] Compare AWS/OCI implementation differences.

**If OCI is skipped, move directly from Day 30 to final release.**

## Phase H — Final portfolio release

### Day 31 if OCI skipped / Day 34 if OCI completed

- [ ] Finish README and final diagrams.
- [ ] Document Terraform modules.
- [ ] Include security findings/remediations.
- [ ] Include SOC incident evidence/runbooks.
- [ ] Include recovery/rebuild evidence.
- [ ] Include cost-awareness section.
- [ ] Complete ADRs.
- [ ] Secret-scan repository.
- [ ] Tag/release `v1.0`.
- [ ] Write three resume bullets.
- [ ] Prepare 90-second architecture explanation.
- [ ] Prepare five interview stories.

# 5. Accelerated completion target

### AWS + Terraform + Cloud Security + Cloud SOC only

**Target: ~31 focused project days total.**

### With optional OCI transfer

**Target: ~34 focused project days total.**

This replaces the previous assumption that every major AWS layer must first be built extensively through the console.

# 6. Definition of Done

The project is complete only when the learner can independently:

- explain the target architecture from requirements;
- reason about public/private network paths;
- derive least-privilege SG and IAM rules;
- build/rebuild DEV with modular Terraform;
- read and challenge Terraform plans;
- detect/remediate insecure IaC;
- investigate AWS API changes from audit evidence;
- interpret useful network/monitoring telemetry;
- triage at least five controlled security incidents;
- create incident timelines and remediation;
- feed lessons back into Terraform/IAM/guardrails;
- recover/rebuild infrastructure;
- explain key cloud cost risks;
- present evidence-backed portfolio/interview stories.

Console familiarity is required, but repeated manual construction is not.
