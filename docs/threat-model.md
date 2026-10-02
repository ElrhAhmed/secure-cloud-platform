# AtlasDesk Threat Model and Cloud Misconfiguration Register

## 1. Purpose

This document captures the Week 1 Day 5 threat-modeling exercise for AtlasDesk.

The goal is to identify realistic cloud misconfigurations and map each one to:

- risk;
- preventive controls;
- detective controls;
- verification expectations.

The working pattern is:

```text
MISCONFIGURATION → RISK → PREVENTION → DETECTION → VERIFICATION
```

---

## 2. Risk Register

| # | Misconfiguration / Risk | Primary Risk | Preventive Controls | Detective Controls | Verification |
|---|---|---|---|---|---|
| 1 | Database security group allows `0.0.0.0/0` on PostgreSQL/5432 | Internet-wide database attack surface | Keep DB private; allow 5432 only from AtlasDesk app security group; review Terraform changes | AWS Config / posture checks; CloudTrail for security-group changes; VPC Flow Logs for unexpected attempts | Confirm DB is not publicly reachable and only approved app sources can connect |
| 2 | AtlasDesk app workload is directly exposed to the Internet | Bypasses the controlled entry layer and increases workload attack surface | Keep app workloads private; allow inbound app traffic only from the approved load-balancing layer | Config / security findings; VPC Flow Logs; CloudTrail for security-group changes | Attempt direct Internet access and confirm it fails |
| 3 | SSH is open to `0.0.0.0/0` on production workloads | Internet-wide remote-administration exposure | Avoid direct SSH where possible; restrict admin paths and approved sources; reject unsafe IaC changes | Config / security findings; CloudTrail for SG changes; VPC Flow Logs | Confirm port 22 is not reachable from arbitrary Internet sources |
| 4 | Developer has excessive PROD permissions | Compromised developer credentials inherit excessive production access | Least privilege; environment-specific permissions; restricted PROD access; controlled deployment role | CloudTrail for sensitive PROD API activity; IAM/security findings | Review effective permissions and confirm developer cannot perform high-impact PROD actions |
| 5 | Long-lived AWS keys are committed to Git | Credential theft and unauthorized AWS API access | Workload roles; temporary credentials; no hardcoded secrets; secret scanning / pre-commit checks | Git secret scanning; CloudTrail for unusual source locations or actions | Confirm exposed key is revoked and no long-lived project credentials exist in the repository |
| 6 | CloudTrail is disabled, deleted, or modified unexpectedly | Reduced audit visibility and weaker incident investigation | Restrict logging administration; protect trail configuration; apply guardrails where appropriate | Alert on logging changes such as stop/delete/update operations; monitor trail health | Confirm audit logging remains enabled and test that configuration changes generate events |
| 7 | Sensitive S3 bucket is publicly accessible | Unauthorized Internet access to sensitive exports or data | S3 Block Public Access; restrictive bucket policies; least-privilege IAM; Terraform review | AWS Config; Security Hub; CloudTrail for bucket policy / ACL changes; access logging where justified | Validate anonymous/public access is denied |
| 8 | Encryption at rest is disabled for production data | Reduced protection if storage, snapshots, or backups are exposed | Encryption-by-default; approved KMS usage where appropriate; enforce through IaC and policy | AWS Config / posture checks; Security Hub; configuration review | Confirm production data stores and backups are encrypted |
| 9 | Terraform change introduces unsafe network exposure | Repeatable automation can deploy an insecure configuration at scale | Code review; IaC security scanning; restricted deployment role; policy checks | Post-deployment Config/security findings; CloudTrail for applied changes | Compare deployed configuration to reviewed plan and confirm exposure is absent |
| 10 | Emergency Admin is used for normal operations | Permanent high privilege increases blast radius and weakens separation of duties | Break-glass-only process; strong authentication; normal roles for routine work | CloudTrail / role-assumption monitoring; alert on Emergency Admin use | Review every use and confirm access is restricted again after the event |
| 11 | Application uses a human user's AWS credentials | Human compromise can become workload compromise and audit ownership becomes unclear | Dedicated workload role; temporary credentials; separate human and machine identities | CloudTrail identity analysis; credential inventory review | Confirm application receives only workload-role credentials |
| 12 | Application role or DB identity has excessive privileges | Compromised app can perform unnecessary destructive or administrative actions | Least-privilege workload IAM and database permissions; separate admin identities | CloudTrail for unexpected AWS API calls; database audit/logging where available | Test that the app cannot perform administrative actions outside its required scope |
| 13 | Audit/security findings are readable but no one reviews them | Security events can exist without response | Ownership, triage process, alert routing, runbooks | Monitoring dashboards / alerting and review cadence | Generate a test finding/event and confirm it reaches the expected operator |
| 14 | Production backups are deleted or recovery is untested | Data loss or prolonged outage during an incident | Protected backups; restricted deletion rights; recovery procedure | CloudTrail for backup deletion/change; backup health monitoring | Perform recovery test and capture evidence |

---

## 3. Key Detection Distinctions

### CloudTrail

CloudTrail helps answer control-plane questions such as:

- who changed a security group;
- what AWS API call was made;
- when the change occurred;
- which resource was targeted;
- whether the request succeeded;
- where the API call originated.

### VPC Flow Logs

VPC Flow Logs help answer network-traffic questions such as:

- which source attempted to connect;
- which destination and port were targeted;
- whether traffic was accepted or rejected;
- whether unexpected network activity occurred after a misconfiguration.

These telemetry sources solve different investigation problems and should not be treated as interchangeable.

---

## 4. Preventive vs Detective Controls

A preventive control tries to stop an unsafe state from occurring.

Examples:

- private database placement;
- restrictive security groups;
- IAM least privilege;
- S3 Block Public Access;
- encryption-by-default;
- IaC review and scanning.

A detective control identifies an unsafe state or suspicious activity after or while it occurs.

Examples:

- CloudTrail;
- VPC Flow Logs;
- AWS Config;
- Security Hub;
- security findings and alerts;
- secret scanning.

A mature design uses both because preventive controls can fail or be changed.

---

## 5. Security Principles Reinforced on Day 5

- A control being disabled is itself a security event.
- Network exposure and identity privilege both contribute to blast radius.
- Audit logs and network telemetry answer different questions.
- Automation can reproduce secure configurations or insecure ones at scale.
- Long-lived credentials increase risk and should be avoided where temporary roles are available.
- Production data requires layered protection: access control, network isolation, and encryption.
- Break-glass privilege must remain exceptional and auditable.
- Detection is useful only if findings can be triaged and acted upon.

---

## 6. Day 5 Checkpoint

The Day 5 requirement of identifying at least 10 cloud risks/misconfigurations with preventive and detective controls is satisfied by this register.

The next step is to use these risks to guide later Terraform guardrails, telemetry, investigation exercises, and remediation tests.
