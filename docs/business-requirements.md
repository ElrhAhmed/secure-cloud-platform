# AtlasDesk Business Requirements

## 1. Document Purpose

This document defines the business, security, operational, environment, and cost requirements for Atlas Technologies' customer-facing SaaS platform, **AtlasDesk**.

The purpose of this document is to define **what the platform must achieve** before selecting specific AWS services or implementation details.

---

## 2. Organization Scenario

Atlas Technologies is a software company that provides **AtlasDesk**, a lightweight cloud-based helpdesk and support-ticketing SaaS platform for small and medium-sized businesses.

Customer organizations use AtlasDesk to manage support requests. End users can create and track tickets, while support agents can review assigned tickets, update ticket status, and add resolution notes.

The platform is intended to be secure, available, auditable, reproducible, and affordable to operate in a student lab while still modeling production-style cloud architecture.

---

## 3. Application Scope

AtlasDesk provides the following core application capabilities:

- User sign-in and account access.
- Create support tickets.
- View ticket status and ticket history.
- Update permitted ticket information.
- Support-agent ticket assignment and management.
- Ticket status transitions such as:
  - OPEN
  - IN_PROGRESS
  - RESOLVED
- Basic organization and user profile information.

The project intentionally keeps application functionality simple so the primary focus remains cloud architecture, security, automation, observability, and incident response.

---

## 4. Users and Actors

### External Users

#### Customer User

A customer user can:

- authenticate to AtlasDesk;
- create support tickets;
- view tickets belonging to the user's organization;
- update information permitted by the application.

#### Customer Organization Administrator

A customer organization administrator can:

- manage users within the organization;
- view organization-level ticket information;
- manage limited organization configuration.

### Internal Users

#### Developer

A developer:

- develops and tests AtlasDesk;
- works primarily in development and staging;
- must not have unrestricted production administration.

#### Cloud / Platform Engineer

A Cloud or Platform Engineer:

- manages infrastructure;
- performs approved platform changes;
- troubleshoots infrastructure and service issues.

#### Security Auditor

A Security Auditor:

- reviews logs and security evidence;
- investigates relevant security events;
- requires visibility without unnecessary production-modification privileges.

### Machine Identities

Machine identities include:

- AtlasDesk application workloads;
- infrastructure deployment automation.

Human users and machine identities must be treated separately when access controls are designed.

---

## 5. Environment Model

Atlas Technologies uses three application environments:

### Development

Purpose:

- application development;
- experimentation;
- infrastructure learning and testing.

Developer permissions may be broader here than in production.

### Staging

Purpose:

- production-like validation;
- deployment testing;
- security and integration testing before production release.

### Production

Purpose:

- serve real customer traffic;
- protect customer data;
- provide the highest level of access restriction and operational control.

Production access must be more restrictive than development access.

The target enterprise design may use stronger account-level isolation, while the student implementation may use a simplified cost-aware model.

---

## 6. Business Requirements

### BR-001 — Secure Customer Access

AtlasDesk must be securely reachable by authorized customers over the Internet.

### BR-002 — Application Availability

The production design must support reasonable availability, scaling, failure recovery, and infrastructure reconstruction concepts.

### BR-003 — Tenant Data Isolation

Users from one customer organization must not be able to access data belonging to another customer organization unless explicitly authorized by the application design.

A failure of this control is considered a confidentiality and authorization issue.

### BR-004 — Environment Separation

Development, staging, and production must be logically separated.

Changes and permissions that are acceptable in development must not automatically be acceptable in production.

---

## 7. Security Requirements

### BR-SEC-001 — Minimize Direct Internet Exposure

Application workloads must not be directly exposed to the Internet unless there is a documented requirement.

Internet traffic should reach AtlasDesk through an approved public entry path.

### BR-SEC-002 — Private Data Layer

The database must remain private and must not be directly reachable from the public Internet.

### BR-SEC-003 — Restricted Application-to-Database Connectivity

Only authorized AtlasDesk application workloads should be able to initiate database connections required by the application.

### BR-SEC-004 — Least-Privilege Access

Human and machine identities must receive only the permissions required for their responsibilities.

Production administration must be more restrictive than development administration.

### BR-SEC-005 — Controlled Administrative Access

Administrative access must be authenticated, restricted, and auditable.

### BR-SEC-006 — Secret Protection

Secrets must not be hardcoded in:

- application source code;
- Terraform configuration;
- Git repositories;
- screenshots;
- documentation.

### BR-SEC-007 — Tenant Authorization

Application authorization must prevent users from accessing resources belonging to other customer organizations.

Network access controls alone are not sufficient to enforce tenant isolation.

### BR-SEC-008 — Data Protection

Customer account and ticket data must be protected against unauthorized access and unintended exposure.

Encryption controls must be used where appropriate to the platform design.

---

## 8. Observability and Audit Requirements

### BR-OBS-001 — Infrastructure Auditability

Important infrastructure, identity, and security changes must generate sufficient audit evidence to answer:

- who performed the action;
- what action was performed;
- when it occurred;
- which resource was affected;
- where the request originated where available;
- whether the action succeeded or failed.

### BR-OBS-002 — Security Investigation Capability

Suspicious identity, network, and configuration activity must be detectable and investigable using cloud-native telemetry where practical.

### BR-OBS-003 — Operational Visibility

The platform must produce sufficient monitoring information to identify meaningful workload or infrastructure failures.

---

## 9. Automation and Recovery Requirements

### BR-AUTO-001 — Infrastructure Reproducibility

The target cloud infrastructure must eventually be reproducible using Terraform.

### BR-AUTO-002 — Reviewable Changes

Infrastructure changes expressed as code must be reviewable before deployment.

### BR-REC-001 — Recovery

The platform design must support recovery from controlled infrastructure failures and accidental resource loss.

Recovery is not considered complete until expected behavior has been revalidated.

---

## 10. Project Success Criteria

The project is considered successful when evidence demonstrates that:

1. Customers can securely reach AtlasDesk over the Internet.
2. Application workloads are not unnecessarily exposed.
3. The database is private and reachable only through the intended application path.
4. Customer organizations are isolated from one another at the application authorization layer.
5. Development, staging, and production are logically separated.
6. Developers do not have unrestricted production administration.
7. Secrets are not stored in source code or committed Terraform configuration.
8. Important cloud changes can be traced to an identity, action, time, and affected resource.
9. Suspicious cloud activity can be investigated using available telemetry.
10. The AWS environment can be built and rebuilt using Terraform during the automation phase.
11. At least one controlled failure/recovery scenario is successfully completed and verified.
12. The implementation remains compatible with the project's student-budget cost strategy.
13. Equivalent architecture concepts can later be explained and selectively reproduced on OCI.

---

## 11. Out of Scope

The following items are intentionally outside the scope of this project:

- complex custom SaaS application development;
- Kubernetes, EKS, or OKE;
- permanent enterprise AWS Organizations or Control Tower deployment;
- permanent multi-account production infrastructure;
- permanent high-availability infrastructure that creates unnecessary lab cost;
- active-active AWS and OCI architecture;
- AWS-to-OCI site-to-site VPN connectivity;
- full enterprise SOC, SIEM, or SOAR implementation;
- large-scale microservices architecture;
- production customer onboarding, billing, or subscription-management functionality.

The Cloud SOC portion of the project is intentionally focused on cloud detection and response rather than building a complete enterprise SOC.

---

## 12. Cost-Control Rules

The project follows the principle:

> **Architect like an enterprise. Spend like a student.**

The following rules apply:

1. No potentially billable resource should be deployed without a clear learning or validation purpose.
2. Pricing or trial conditions should be reviewed before enabling paid or trial-based services.
3. Potentially expensive resources such as NAT Gateways, load balancers, managed databases, persistent compute, and advanced security services should be temporary unless clearly required.
4. Evidence must be captured before temporary infrastructure is destroyed.
5. Temporary billable resources must be cleaned up after validation.
6. Active cloud resources and cleanup requirements must be reviewed at session close.
7. Idle infrastructure should not remain running without justification.
8. Cloud credentials, secrets, or Terraform state containing sensitive information must never be committed to the repository.
9. Cost visibility and budget controls must be configured before meaningful cloud deployment begins.

---

## 13. Core Architecture Principles Derived from Requirements

The Day 1 business analysis produces the following architecture principles:

### Network Segmentation

Internet users must not directly access the database.

### Least Privilege

Production permissions must be more restrictive than development permissions.

### Tenant Isolation

Application-level authorization must prevent one customer organization from accessing another organization's data.

### Auditability

Sensitive infrastructure changes must be attributable to an identity and timestamp.

### Reproducibility

Infrastructure must become reproducible through Infrastructure as Code.

### Cost Awareness

Production-grade architecture may be documented even when expensive resources are deployed only temporarily for validation.

---

## 14. Day 1 Status

This document is the required Day 1 business-requirements artifact.

Day 1 should only be marked complete after this document has been reviewed and the repository commit has been verified.
