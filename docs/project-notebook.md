# Secure Cloud Platform — Project Notebook

## Purpose

This notebook captures concise, high-value concepts learned during the **Enterprise Secure Cloud Platform + Cloud SOC** project.

It is intentionally different from the formal project documentation and evidence files. The goal is to build a personal reference for:

- future technical interviews;
- cloud architecture revision;
- security concepts;
- Terraform/IaC lessons;
- troubleshooting patterns;
- Cloud SOC and incident-response lessons;
- AWS ↔ OCI concept transfer.

Only useful, reusable notions should be added here. Avoid copying documentation verbatim.

---

## How to use this notebook

When an important notion appears during the project, capture it in a compact format:

```markdown
### Concept

**Definition:**

**Why it matters:**

**Example / architecture context:**

**Interview takeaway:**
```

---

# Identity & Access Management

## Root user vs IAM identities

**Definition:**  
The AWS root user is the account-owner identity and has extremely broad account-level authority. IAM identities are separate identities whose permissions are defined through policies and roles.

**Why it matters:**  
Root credentials should not be used for routine engineering work. Daily administration should use an appropriately authorized identity with only the permissions needed for the job.

**Security principle:**  
The more powerful an identity is, the less frequently it should be used.

**Compromise impact:**  
If root credentials are compromised, the potential impact is account-wide. If a narrowly privileged identity is compromised, the attacker's possible actions are limited by that identity's permissions.

**Interview takeaway:**  
Use the root user only for exceptional/account-level operations, protect it strongly with MFA, and use least-privileged IAM identities or roles for routine work.

---

## Attack surface vs blast radius

**Attack surface:**  
The total set of possible entry points an attacker could try to exploit to gain access to a system. Examples include Internet-facing services, open ports, exposed APIs, login interfaces, credentials, public storage, vulnerable software, and unnecessary administrative endpoints.

**Blast radius:**  
The amount of damage or scope of impact possible after an attacker has already gained access. It depends on the compromised identity's permissions, reachable systems, network segmentation, data access, and available privileges.

**Key distinction:**

- Reducing **attack surface** makes it harder for an attacker to get in.
- Reducing **blast radius** limits what an attacker can do after getting in.

**AWS example:**  
Removing an unnecessary public SSH port reduces the **attack surface** because there is one less Internet-accessible entry point.

Giving a Developer only the IAM permissions required for DEV reduces the **blast radius** because, if that identity is compromised, the attacker cannot automatically administer PROD.

**Architecture lesson:**  
Strong cloud security should address both:

1. minimize unnecessary exposure;
2. assume compromise is still possible and limit its impact through least privilege, segmentation, and isolation.

**Interview takeaway:**  
Attack surface answers **“How can an attacker get in?”** while blast radius answers **“How much damage can they do once they are in?”** Least privilege primarily reduces blast radius; removing unnecessary exposure primarily reduces attack surface.

---

## Principle of least privilege

**Definition:**  
Grant an identity only the permissions required to perform its legitimate responsibilities, and no more.

**Why it matters:**  
Least privilege limits accidental changes, insider misuse, and the impact of compromised credentials.

**Architecture example:**  
A Developer may need broad permissions in DEV but should not automatically receive unrestricted production administration.

**Interview takeaway:**  
Least privilege is not only about denying access. It is about matching permissions to actual responsibilities and continuously removing unnecessary capabilities.

---

# Networking

## Resource names vs tags

**Resource name:**  
A human-readable identifier that helps engineers recognize a resource, for example `dev-vpc` or `prod-app-server`.

**Tag:**  
Structured metadata attached to a resource as key/value pairs, for example `Environment=dev`, `Project=secure-cloud-platform`, or `ManagedBy=terraform`.

**Key difference:**  
A resource name is mainly for people. Tags are structured metadata that can be used by cloud tooling and operational processes for filtering, cost allocation, automation, governance, ownership, and cleanup.

**Important caution:**  
Tags are not automatically more trustworthy than names. Both names and tags can be configured incorrectly. For example:

```text
Name = dev-vpc
Environment = prod
```

This is not a valid source-of-truth relationship; it is a configuration inconsistency that should be detected and corrected.

**Architecture example:**  
For the DEV VPC, a consistent naming/tagging model could be:

```text
Name        = dev-vpc
Project     = secure-cloud-platform
Environment = dev
Owner       = platform-team
ManagedBy   = manual
Purpose     = dev-network
```

Later, when Terraform manages the resource, `ManagedBy` can change to `terraform`.

**Why it matters:**  
Tags let teams answer operational questions such as: Which environment is this in? Who owns it? Which project pays for it? Can it be safely deleted? Was it created manually or by IaC?

**Interview takeaway:**  
Names improve readability; tags provide structured metadata that supports operations, FinOps, governance, automation, and cleanup. Do not treat tags as inherently correct—consistency must be enforced.

> Concepts will be added as we progress through VPC, subnets, routing, Security Groups, NACLs, load balancing, and private application/data layers.

---

# Terraform / Infrastructure as Code

> Concepts will be added as we move into the Terraform phase.

---

# Cloud Security

> Preventive controls, encryption, secrets, guardrails, and IaC-security lessons will be added here.

---

# Detection & Incident Response

> CloudTrail, CloudWatch, VPC Flow Logs, GuardDuty, investigation workflows, timelines, containment, and remediation lessons will be added here.

---

# AWS ↔ OCI Concept Mapping

> Cross-cloud mappings will be added during the OCI transfer phase.

---

# Interview Quick Revision

Use this section later for short questions and concise answers that can be reviewed before interviews.
