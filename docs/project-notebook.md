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
The set of possible entry points, interfaces, services, credentials, or exposures that an attacker could attempt to exploit.

**Blast radius:**  
The amount of damage an attacker can cause after gaining access.

**Example:**  
Using a less-privileged IAM identity does not necessarily reduce the number of ways an attacker can attempt to compromise that identity, but it reduces what the attacker can do after compromise. Therefore, least privilege primarily reduces **blast radius**.

**Interview takeaway:**  
Do not confuse preventing entry with limiting impact. Good security architecture does both.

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
