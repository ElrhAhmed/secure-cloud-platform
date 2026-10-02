# AtlasDesk AWS Architecture — Version 1

## 1. Purpose

This document captures the Day 2 target architecture for AtlasDesk before implementation in the AWS console.

The design is derived from the business requirements defined in `docs/business-requirements.md`.

The architecture follows three primary layers:

1. Public / edge layer
2. Private application layer
3. Private data layer

The design also identifies trust boundaries and the intended successful traffic path.

---

## 2. Architecture Diagram v1

```mermaid
flowchart TB
    U["Internet Users"]

    subgraph AWS["AWS Region"]
      direction TB

      EDGE["DNS / TLS / Edge Services"]

      subgraph VPC["AtlasDesk VPC"]
        direction TB

        subgraph PUB["Public / Edge Layer"]
          ALB["Application Load Balancer"]
        end

        subgraph APP["Private Application Layer"]
          direction LR
          A1["AtlasDesk App A\nAvailability Zone A"]
          A2["AtlasDesk App B\nAvailability Zone B"]
        end

        subgraph DATA["Private Data Layer"]
          DB["Private PostgreSQL Database"]
        end
      end

      SEC["Identity / Logging / Monitoring / Secrets / Encryption"]
    end

    U -->|"HTTPS 443"| EDGE
    EDGE --> ALB
    ALB -->|"Approved application traffic"| A1
    ALB -->|"Approved application traffic"| A2
    A1 -->|"PostgreSQL 5432"| DB
    A2 -->|"PostgreSQL 5432"| DB

    SEC -.-> ALB
    SEC -.-> A1
    SEC -.-> A2
    SEC -.-> DB

    U -. "DENY direct access" .-> A1
    U -. "DENY direct access" .-> A2
    U -. "DENY direct DB access" .-> DB
```

The Mermaid source is also stored separately at:

`diagrams/architecture-v1.mmd`

---

## 3. Layer Placement

### Public / Edge Layer

Purpose:

- provide the controlled Internet-facing entry point;
- accept customer HTTPS traffic;
- forward approved application traffic to healthy private application workloads.

Target component:

- Application Load Balancer

The public entry layer is Internet-facing because AtlasDesk customers require access from the Internet.

### Private Application Layer

Purpose:

- run AtlasDesk application logic;
- authenticate and authorize users;
- process ticket operations;
- communicate with the private data layer.

The application workloads are not intended to receive arbitrary direct Internet connections.

The production target uses more than one workload across separate Availability Zones to improve:

- high availability;
- fault tolerance;
- load distribution;
- scalability.

### Private Data Layer

Purpose:

- store AtlasDesk users, organizations, tickets, assignments, status, timestamps, and related application data.

The database must not be directly reachable from the public Internet.

Only authorized application workloads should initiate the required database connection.

---

## 4. Primary Traffic Flow

The expected successful request path is:

1. A customer resolves the AtlasDesk service endpoint.
2. The customer establishes an HTTPS connection over TCP/443.
3. The public entry layer receives the request.
4. The load balancer forwards the request to a healthy private AtlasDesk application workload.
5. The application authenticates the user and performs application-level authorization.
6. If data access is required, the application initiates a PostgreSQL connection to the private database on TCP/5432.
7. The database processes only operations allowed to the application's database identity.
8. The response returns through the application and public entry layer to the customer.

---

## 5. Intended Network Decisions

| Source | Destination | Port / Purpose | Decision | Reason |
|---|---|---:|---|---|
| Internet | Public entry layer | HTTPS/443 | Allow | Customers must securely reach AtlasDesk |
| Internet | Private application workload | Application port | Deny | Customers must use the controlled public entry path |
| Internet | Private database | PostgreSQL/5432 | Deny | Database has no business requirement for public access |
| Public entry layer | Private application workload | Application traffic | Allow | Required to deliver customer requests |
| Private application workload | Private database | PostgreSQL/5432 | Allow | Required for AtlasDesk data operations |

Everything else should be denied unless a later requirement justifies an additional flow.

---

## 6. Trust Boundaries

### Trust Boundary 1 — Internet to Platform

The Internet is untrusted.

Controls are required before traffic is accepted by AtlasDesk, including encrypted transport and restricted exposed services.

### Trust Boundary 2 — Public Entry Layer to Private Application Layer

The public entry layer may receive Internet traffic, but the application workloads remain private.

The application should accept traffic from the approved upstream layer rather than arbitrary Internet hosts.

### Trust Boundary 3 — Application Layer to Data Layer

Private placement does not imply unlimited trust.

The application receives only the network connectivity and database privileges required to perform AtlasDesk operations.

A compromised application workload must not automatically receive unrestricted database-administration privileges.

### Trust Boundary 4 — SaaS Tenant Isolation

Tenant isolation is primarily an application-authorization concern.

For example:

- Company A user → Company A ticket: allowed when authorized.
- Company A user → Company B ticket: denied.

Network controls alone cannot enforce ticket ownership or tenant membership.

### Trust Boundary 5 — Environment Isolation

Development, staging, and production have different trust and risk levels.

Production access must be more restricted than development access.

Detailed environment governance is defined on Day 3.

---

## 7. Availability and Scaling Rationale

A single application workload would be a single point of failure.

The production target therefore places multiple AtlasDesk application workloads across separate Availability Zones behind the load balancer.

This provides two distinct benefits:

### High Availability

If one workload or Availability Zone becomes unavailable, the load balancer can continue sending requests to a healthy workload.

### Load Distribution

Requests can be distributed across multiple workloads so one server is less likely to become saturated during higher traffic.

The student lab may deploy fewer resources temporarily to control cost while retaining this production target in the architecture.

---

## 8. Security Principles Established on Day 2

- Public exposure must be justified by a business requirement.
- Application workloads should remain private where direct Internet exposure is unnecessary.
- The database must remain private.
- Network access follows least privilege.
- Private network placement does not mean full trust.
- Database privileges must also follow least privilege.
- Tenant isolation requires application-level authorization.
- Production architecture should avoid obvious single points of failure.
- Availability and scalability are separate but complementary design goals.

---

## 9. Day 2 Evidence Status

This document and `diagrams/architecture-v1.mmd` form the Day 2 architecture evidence.

Day 2 should only be marked complete after the architecture has been reviewed against the business requirements and the repository changes have been verified.
