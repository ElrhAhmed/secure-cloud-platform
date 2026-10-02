# AtlasDesk IAM Access Matrix

## 1. Purpose

This document defines the Day 4 identity and access model for AtlasDesk.

The goal is to apply least privilege, separation of duties, and clear separation between:

- human identities;
- machine/deployment identities;
- workload identities;
- routine access;
- emergency access.

---

## 2. Identity Categories

### Human Identities

- Developer
- Cloud Engineer
- Security Auditor
- Read Only
- Emergency Admin

### Machine / Workload Identities

- Deployment Role
- AtlasDesk Application Role

Human credentials must not be reused by applications or deployment systems.

---

## 3. IAM Access Matrix

| Role | DEV | STAGING | PROD | Infrastructure Changes | IAM Changes | Security Logs / Findings | Secrets | Deploy Infrastructure |
|---|---|---|---|---|---|---|---|---|
| Developer | Broad app-related access | Limited | Very limited | DEV-focused | No | Limited read | No direct secret administration | No |
| Cloud Engineer | Broad | Broad | Controlled | Yes | Limited; explicit justification required in PROD | Read | Controlled | Yes |
| Security Auditor | Read | Read | Read | No | Read only | Read | No modification | No |
| Deployment Role | As required | As required | As required | Yes, within approved scope | Only if explicitly required | Minimal | Only if deployment requires it | Yes |
| Read Only | Read | Read | Read | No | Read only | Read | No | No |
| Emergency Admin | Emergency only | Emergency only | Emergency only | Yes when activated | Yes when activated | Yes | Yes if required | Yes |

This matrix defines intended access patterns, not final AWS policy documents.

Final policy scope will be implemented later and validated against the actual resources created.

---

## 4. Role Intent

### Developer

Purpose:

- build and troubleshoot AtlasDesk;
- work primarily in DEV;
- have limited access to STAGING;
- have very limited direct PROD access.

Developers must not receive routine IAM administration rights.

### Cloud Engineer

Purpose:

- design and operate networking, compute, infrastructure automation, and platform services;
- perform controlled infrastructure changes.

Cloud Engineers may require broad infrastructure permissions, but PROD IAM changes are considered sensitive and must require explicit justification and tighter control.

### Security Auditor

Purpose:

- investigate and verify security posture;
- inspect audit activity, IAM configuration, networking, and security findings.

The Security Auditor should be able to observe but not modify infrastructure.

### Deployment Role

Purpose:

- allow Terraform or CI/CD automation to deploy approved infrastructure.

The role should receive permissions aligned with the resources it is expected to manage.

It should not default to permanent unrestricted AdministratorAccess.

### Read Only

Purpose:

- inspect cloud resources without changing them.

Useful for architecture review, troubleshooting, support, and low-risk operational visibility.

### Emergency Admin

Purpose:

- provide exceptional break-glass access when normal access is insufficient.

Requirements:

- not used for normal daily operations;
- strong authentication;
- exceptional activation;
- full logging;
- post-use review;
- access restricted again after the emergency.

---

## 5. Sensitive Actions

The following actions or action categories require stronger scrutiny:

- IAM policy creation or modification;
- role trust-policy changes;
- attaching highly privileged policies;
- security group changes that increase exposure;
- making a database publicly reachable;
- disabling CloudTrail or other audit logging;
- deleting production infrastructure;
- deleting or disabling backups;
- modifying KMS key access;
- accessing or changing secrets;
- changing production network boundaries;
- changing permissions that can cause privilege escalation.

These actions should be treated differently from ordinary read-only or low-risk operational actions.

---

## 6. Workload Identity

AtlasDesk workloads must not store long-lived AWS access keys in application configuration.

Preferred model:

```text
AtlasDesk workload
      ↓
Workload role
      ↓
Temporary AWS credentials
      ↓
Only required AWS API actions
```

Benefits:

- temporary credentials;
- automatic rotation;
- smaller blast radius;
- easier revocation;
- better auditability;
- no dependency on a human user's credentials.

Example future permissions may include narrowly scoped access to:

- application secrets;
- required logging destinations;
- specific storage resources.

Exact permissions will be defined only when those services are introduced.

---

## 7. Separation of Duties

The IAM model intentionally separates:

- developers from production administration;
- auditors from infrastructure modification;
- humans from deployment automation;
- applications from human credentials;
- routine access from emergency privilege.

This reduces the chance that one compromised identity can perform every high-impact action in the environment.

---

## 8. Day 4 Decision Summary

- Apply least privilege to all identities.
- Separate human and machine identities.
- Security Auditor is read-focused and cannot modify infrastructure.
- Deployment Role is scoped to approved infrastructure responsibilities.
- Emergency Admin is break-glass only.
- Cloud Engineer PROD IAM changes require explicit justification.
- AtlasDesk uses workload roles and temporary credentials instead of long-lived keys.
- Sensitive identity, logging, network, data, and encryption actions receive stronger controls.
