# Day 6 — AWS Account Security and Cost Controls

**Project:** Enterprise Secure Cloud Platform + Cloud SOC  
**CDC position:** Week 2 / Day 6  
**Pillar:** BUILD / PROTECT  
**Architecture location:** AWS account foundation before network deployment  
**Status:** Implemented and verified during the project session

---

## Objective

Establish a safe AWS account baseline before creating project infrastructure.

The Day 6 goal is to reduce account-compromise risk, avoid routine root usage, establish cost visibility, define consistent tagging, and document a safe cleanup approach.

---

## 1. Root and Administrative Access

### Requirement

The AWS root user must be strongly protected and should not be used for routine engineering work.

### Design decision

Use the root identity only for exceptional/account-level operations and use a separate IAM administrative identity for routine project work.

### Verified state

- Root MFA: enabled
- Root access keys: none
- Routine administrative identity: separate IAM user
- IAM user MFA: enabled
- IAM user group: `Administrators`
- Attached policy: `AdministratorAccess`

### Security reasoning

The root user has account-owner-level authority. If root credentials are compromised, the potential blast radius is extremely large.

Using a separate daily identity reduces unnecessary root exposure. MFA protects against password-only compromise, while later least-privilege work will reduce the blast radius of compromised identities.

### Important distinction

- **Attack surface**: possible ways an attacker can gain access.
- **Blast radius**: how much damage can be done after access is gained.

MFA primarily helps prevent account takeover. Least privilege primarily limits blast radius.

---

## 2. Cost Monitoring with AWS Budgets

### Requirement

Cost visibility must be configured before meaningful AWS resources are deployed.

### Design decision

Create a dedicated monthly project cost budget and use notification thresholds rather than automated budget actions during the learning phase.

### Implemented budget

- Budget name: `secure-cloud-platform-monthly-budget`
- Type: Cost budget
- Period: Monthly
- Budget amount: USD 50
- Alert 1: 50% of budgeted amount — actual cost
- Alert 2: 80% of budgeted amount — actual cost
- Alert 3: 100% of budgeted amount — actual cost
- Budget actions: none

### Why no automatic budget action yet?

Budget actions can modify IAM permissions or stop selected resources, but they introduce additional IAM and automation complexity. During the learning phase, alerts are used to trigger manual investigation and cleanup.

### Cost-control principle

> A budget is a visibility and warning mechanism, not a guaranteed hard spending cap.

The project will additionally control cost through temporary deployment, explicit cleanup, and resource tagging.

---

## 3. Resource Tagging Standard

### Requirement

Project resources must be identifiable for ownership, cleanup, governance, and cost tracking.

### Tagging standard

```text
Project      = secure-cloud-platform
Environment  = dev | staging | prod
Owner        = platform-team
ManagedBy    = manual | terraform
Purpose      = <short-resource-purpose>
```

A human-readable `Name` tag will also be used where appropriate.

### Example

```text
Name         = secure-cloud-platform-dev-vpc
Project      = secure-cloud-platform
Environment  = dev
Owner        = platform-team
ManagedBy    = manual
Purpose      = dev-network
```

### Operational reasoning

- `Project` identifies all resources belonging to this project.
- `Environment` separates DEV/STAGING/PROD.
- `Owner` identifies the responsible team.
- `ManagedBy` distinguishes console-created resources from Terraform-managed resources.
- `Purpose` explains why the resource exists.

### Name vs tag

A resource name is primarily a human-readable label. Tags are structured metadata used by cloud tooling and operational processes.

Neither is automatically trustworthy. A mismatch such as:

```text
Name = dev-vpc
Environment = prod
```

is a configuration inconsistency that must be corrected.

---

## 4. Safe Teardown Procedure

### Requirement

Temporary resources must be removed safely and dependencies must be understood before deletion.

### Procedure

1. Identify resources using `Project` and `Environment` tags.
2. Review resource dependencies before deletion.
3. Remove temporary billable resources first.
4. Verify no unnecessary EC2 instances, Elastic IPs, NAT Gateways, load balancers, RDS resources, snapshots, volumes, or paid security-service trials remain.
5. Recheck Billing / Cost Explorer after cleanup.
6. Record cleanup evidence for meaningful deployments.

### Dependency principle

Cloud resources form a dependency graph. Deleting a dependency prematurely can break resources that rely on it or make cleanup more difficult.

Example:

```text
Internet Gateway
      ↓
Route Table
      ↓
Public Subnet
      ↓
Load Balancer
```

Teardown must therefore be ordered and evidence-based rather than random.

---

## 5. Security Review

### Controls established

- Root MFA
- No root access keys
- Separate daily administrative identity
- MFA on administrative identity
- Dedicated cost budget
- Standard project tags
- Documented cleanup method

### Known limitation

The daily IAM identity currently has `AdministratorAccess`. This is acceptable for the current student lab bootstrap, but it represents a large blast radius and will be reduced later when least-privilege IAM is implemented.

---

## 6. Evidence

Verified during the session:

- IAM group membership showing `Administrators` with `AdministratorAccess`
- MFA enabled for the IAM user
- Root MFA enabled
- No root access keys
- Dedicated AWS Budget with 50% / 80% / 100% actual-cost alerts

Session screenshots were reviewed in ChatGPT. They should be added to the repository evidence directory separately if portfolio evidence is required.

---

## 7. Key Learning Outcomes

After Day 6, the learner can explain:

- why root should not be used for routine administration;
- how MFA differs from least privilege;
- attack surface vs blast radius;
- how AWS Budgets support cost control;
- why a budget is not a hard spending cap;
- how tags support operations, FinOps, governance, and cleanup;
- why teardown must account for dependencies.

---

## 8. Day 6 Completion Criteria

- [x] Root account security reviewed
- [x] MFA verified
- [x] Root access keys confirmed absent
- [x] Routine administrator identity verified
- [x] Project budget configured
- [x] Tagging standard defined
- [x] Safe teardown procedure defined
- [x] Security reasoning documented

Day 6 is complete.
