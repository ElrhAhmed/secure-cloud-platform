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

## 2. Architecture Diagram

```mermaid
%%{init: {
  "theme": "base",
  "themeVariables": {
    "fontFamily": "Inter, Arial, sans-serif",
    "fontSize": "14px",
    "lineColor": "#64748B",
    "primaryTextColor": "#0F172A",
    "clusterBkg": "#FFFFFF",
    "clusterBorder": "#CBD5E1"
  },
  "flowchart": {
    "curve": "linear",
    "nodeSpacing": 48,
    "rankSpacing": 58,
    "padding": 16
  }
}}%%

flowchart LR

    %% External entry
    USER["Internet Users"]
    EDGE["DNS / TLS / Edge"]

    %% AWS boundary
    subgraph AWS["AWS Region"]
      direction LR

      subgraph VPC["AtlasDesk VPC"]
        direction LR

        subgraph PUBLIC["Public Tier"]
          ALB["Application Load Balancer"]
        end

        subgraph APP["Private Application Tier"]
          direction TB
          APP_A["AtlasDesk App A<br/>AZ-A"]
          APP_B["AtlasDesk App B<br/>AZ-B"]
        end

        subgraph DATA["Private Data Tier"]
          DB[("PostgreSQL Database")]
        end
      end

      subgraph OPS["Security & Operations"]
        direction TB
        IAM["IAM"]
        LOGS["Audit & Monitoring"]
        SECRETS["Secrets & Encryption"]
        TF["Terraform"]
      end
    end

    %% Primary application flow
    USER -->|"HTTPS 443"| EDGE
    EDGE --> ALB
    ALB --> APP_A
    ALB --> APP_B
    APP_A -->|"PostgreSQL 5432"| DB
    APP_B -->|"PostgreSQL 5432"| DB

    %% Cross-cutting controls
    IAM -.-> ALB
    IAM -.-> APP_A
    IAM -.-> APP_B
    LOGS -.-> ALB
    LOGS -.-> APP_A
    LOGS -.-> APP_B
    LOGS -.-> DB
    SECRETS -.-> APP_A
    SECRETS -.-> APP_B
    SECRETS -.-> DB
    TF -.-> VPC

    %% Node styles
    classDef external fill:#0F172A,stroke:#0F172A,color:#FFFFFF,stroke-width:1.5px;
    classDef edge fill:#FFF7ED,stroke:#F97316,color:#9A3412,stroke-width:1.5px;
    classDef public fill:#F5F3FF,stroke:#8B5CF6,color:#5B21B6,stroke-width:1.5px;
    classDef app fill:#EFF6FF,stroke:#3B82F6,color:#1E3A8A,stroke-width:1.5px;
    classDef data fill:#EEF2FF,stroke:#4F46E5,color:#312E81,stroke-width:1.5px;
    classDef ops fill:#F8FAFC,stroke:#94A3B8,color:#334155,stroke-width:1.2px;

    class USER external;
    class EDGE edge;
    class ALB public;
    class APP_A,APP_B app;
    class DB data;
    class IAM,LOGS,SECRETS,TF ops;

    %% Group styles
    style AWS fill:#FFFFFF,stroke:#F59E0B,stroke-width:2px,color:#92400E
    style VPC fill:#F8FAFC,stroke:#2563EB,stroke-width:2px,color:#1E40AF
    style PUBLIC fill:#FAF5FF,stroke:#C4B5FD,stroke-width:1.5px,color:#6D28D9
    style APP fill:#F8FBFF,stroke:#93C5FD,stroke-width:1.5px,color:#1D4ED8
    style DATA fill:#F8FAFF,stroke:#A5B4FC,stroke-width:1.5px,color:#4338CA
    style OPS fill:#FFFFFF,stroke:#CBD5E1,stroke-width:1.5px,color:#475569

    %% Link styles
    linkStyle 0,1,2,3,4,5 stroke:#2563EB,stroke-width:2.2px,color:#1D4ED8
    linkStyle 6,7,8,9,10,11,12,13,14,15,16,17,18 stroke:#94A3B8,stroke-width:1.2px,stroke-dasharray:4 4,color:#64748B

```

The primary architecture diagram is maintained as Mermaid source at:

`diagrams/architecture-v1.mmd`

The diagram intentionally keeps only the major architecture relationships visible. Detailed trust-boundary, allow/deny, and security rationale remains documented in the sections below so the main diagram stays readable.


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

This document and `diagrams/architecture-v1.mmd` form the primary Day 2 architecture evidence.

Day 2 should only be marked complete after the architecture has been reviewed against the business requirements and the repository changes have been verified.
