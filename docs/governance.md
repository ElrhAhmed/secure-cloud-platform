# AtlasDesk Environment Governance and Resource Standards

## 1. Purpose



This document defines the Day 3 governance model for AtlasDesk.

It establishes:

- DEV, STAGING, and PROD responsibilities;
- the enterprise target for environment isolation;
- the student-lab implementation compromise;
- naming conventions;
- mandatory resource tags;
- the principle that production changes should be controlled and auditable.

---

## 2. Environment Responsibilities

| Area | DEV | STAGING | PROD |
|---|---|---|---|
| Primary purpose | Build, experiment, troubleshoot | Validate changes before production | Serve real customers |
| Data | Synthetic / test | Synthetic / test | Production data |
| Change frequency | High | Controlled | Restricted |
| Developer freedom | Broadest | Limited | Minimal direct modification |
| Availability expectation | Low | Moderate | High |
| Monitoring | Basic and evolving | Near-production | Strong |
| Human console changes | Acceptable while learning | Limited | Minimized |
| Cost priority | Very high | High | Balanced with reliability |
| Recovery expectation | Recreate easily | Validate recovery process | Proven recovery required |

The environments represent different risk levels, not merely different resource names.

---

## 3. Environment Isolation Model

### Enterprise Target

A production enterprise would normally prefer separate AWS accounts for major environments and security boundaries.

Example target:

```text
AWS Organization
├── Security / Log Archive
├── Shared Services
├── AtlasDesk DEV
├── AtlasDesk STAGING
└── AtlasDesk PROD
```

Benefits include:

- stronger blast-radius isolation;
- clearer IAM boundaries;
- better billing visibility;
- cleaner audit separation;
- environment-specific guardrails.

### Student-Lab Implementation

For this project, the practical implementation is:

```text
Single AWS Account
├── DEV
├── STAGING
└── PROD
```

Logical separation will be enforced through:

- separate networking;
- environment-aware Terraform structure and state;
- IAM restrictions;
- naming standards;
- mandatory tags;
- controlled production deployment paths.

This is an intentional cost and complexity tradeoff, not the enterprise ideal.

---

## 4. Governance Principles

### Network Isolation Is Not IAM Isolation

Separate VPCs do not prevent a broadly privileged AWS identity from modifying resources across environments.

Therefore:

- VPC boundaries control workload connectivity;
- IAM controls which cloud actions identities may perform.

Both are required.

### Production Changes Should Be Controlled

Direct human modification of PROD should be minimized.

Preferred model:

```text
Developer
  ↓
reviewed infrastructure change
  ↓
Terraform / deployment workflow
  ↓
controlled deployment role
  ↓
PROD
```

This improves reviewability, auditability, reproducibility, drift control, least privilege, and recovery confidence.

---

## 5. Naming Standard

Resource names follow:

```text
<project>-<environment>-<resource>
```

Environment abbreviations:

- `dev`
- `stg`
- `prod`

Examples:

```text
atlasdesk-dev-vpc
atlasdesk-stg-vpc
atlasdesk-prod-vpc
atlasdesk-prod-db
atlasdesk-dev-app
```

Names are human-readable identifiers and are not, by themselves, security boundaries.

---

## 6. Tagging Standard

Core tags:

| Tag | Example | Purpose |
|---|---|---|
| Project | AtlasDesk | Groups resources by project |
| Environment | dev / stg / prod | Identifies environment |
| ManagedBy | Terraform | Identifies source of management |
| Owner | Platform | Identifies responsible function |
| CostCenter | Learning | Supports cost visibility |

Example:

```text
Project     = AtlasDesk
Environment = prod
ManagedBy   = Terraform
Owner       = Platform
CostCenter  = Learning
```

### Source of Truth for Automation

If a resource name and tag disagree, automation should rely on the structured tag rather than parsing the resource name.

Example:

```text
Name        = atlasdesk-prod-db
Environment = dev
```

The structured `Environment` tag is the authoritative metadata for automation and governance checks.

A name/tag mismatch should still be treated as a configuration inconsistency and corrected.

---

## 7. Security Implications

The governance model reduces risk by separating:

- network reachability from cloud authorization;
- development freedom from production control;
- human identities from deployment identities;
- resource display names from structured governance metadata.

Future IAM, Terraform, logging, and cost controls should align with this model.

---

## 8. Day 3 Decision Summary

- DEV, STAGING, and PROD have distinct responsibilities and risk levels.
- Enterprise target: separate AWS accounts for strong environment isolation.
- Student lab: single AWS account with strong logical separation.
- PROD direct human changes should be minimized.
- Controlled Terraform/deployment roles are preferred for production changes.
- Resource naming follows `atlasdesk-<env>-<resource>`.
- Core tags are mandatory.
- Structured tags are authoritative for automation.
