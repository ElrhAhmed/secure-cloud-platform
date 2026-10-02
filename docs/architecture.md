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
    "fontFamily": "Inter, ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, Segoe UI, sans-serif",
    "fontSize": "15px",
    "primaryTextColor": "#0F172A",
    "lineColor": "#475569",
    "clusterBkg": "#FFFFFF",
    "clusterBorder": "#CBD5E1"
  },
  "flowchart": {
    "curve": "basis",
    "htmlLabels": true,
    "nodeSpacing": 42,
    "rankSpacing": 58,
    "padding": 18
  }
}}%%

flowchart TB

    %% ---------- External ----------
    U["👥  Internet Users<br/><span style='font-size:12px'>Customer browsers • Untrusted</span>"]

    %% ---------- AWS ----------
    subgraph AWS["☁️  AWS Region — Production Target"]
      direction TB

      EDGE["🌐  DNS / TLS / Edge<br/><span style='font-size:12px'>Secure service discovery + HTTPS entry</span>"]

      subgraph VPC["🔷  AtlasDesk VPC"]
        direction TB

        subgraph PUB["PUBLIC / EDGE TIER"]
          ALB["⚖️  Application Load Balancer<br/><span style='font-size:12px'>Internet-facing • health-aware routing</span>"]
        end

        subgraph APPLAYER["PRIVATE APPLICATION TIER"]
          direction LR

          subgraph AZA["Availability Zone A"]
            A1["🖥️  AtlasDesk App A<br/><span style='font-size:12px'>Private workload</span>"]
          end

          subgraph AZB["Availability Zone B"]
            A2["🖥️  AtlasDesk App B<br/><span style='font-size:12px'>Private workload</span>"]
          end
        end

        subgraph DATA["PRIVATE DATA TIER"]
          DB[("🗄️  PostgreSQL Database<br/><span style='font-size:12px'>Private • customer + ticket data</span>")]
        end
      end

      subgraph SECOPS["SECURITY & OPERATIONS"]
        direction LR
        IAM["🔐 IAM<br/><span style='font-size:11px'>Identity</span>"]
        AUDIT["📜 Audit<br/><span style='font-size:11px'>Logging</span>"]
        MON["📈 Monitoring<br/><span style='font-size:11px'>Visibility</span>"]
        SECRETS["🔑 Secrets<br/><span style='font-size:11px'>Credentials</span>"]
        ENC["🛡️ Encryption<br/><span style='font-size:11px'>Data protection</span>"]
        IAC["🧱 Terraform<br/><span style='font-size:11px'>Reproducibility</span>"]
      end
    end

    %% ---------- Allowed traffic ----------
    U -->|"① HTTPS / 443"| EDGE
    EDGE -->|"② HTTPS"| ALB
    ALB -->|"③ Approved app traffic"| A1
    ALB -->|"③ Approved app traffic"| A2
    A1 -->|"④ PostgreSQL / 5432"| DB
    A2 -->|"④ PostgreSQL / 5432"| DB

    %% ---------- Explicit denied paths ----------
    U -. "✕ no direct app access" .-> A1
    U -. "✕ no direct app access" .-> A2
    U -. "✕ no direct DB access" .-> DB

    %% ---------- Cross-cutting controls ----------
    IAM -.-> ALB
    IAM -.-> A1
    IAM -.-> A2
    AUDIT -.-> ALB
    AUDIT -.-> A1
    AUDIT -.-> DB
    MON -.-> ALB
    MON -.-> A1
    MON -.-> A2
    SECRETS -.-> A1
    SECRETS -.-> A2
    ENC -.-> DB
    IAC -.-> VPC

    %% ---------- Classes ----------
    classDef external fill:#0F172A,stroke:#0F172A,color:#FFFFFF,stroke-width:2px;
    classDef edge fill:#FFF7ED,stroke:#F97316,color:#7C2D12,stroke-width:2px;
    classDef public fill:#F3E8FF,stroke:#8B5CF6,color:#4C1D95,stroke-width:2px;
    classDef app fill:#FFF7D6,stroke:#F59E0B,color:#78350F,stroke-width:2px;
    classDef data fill:#EEF2FF,stroke:#4F46E5,color:#1E1B4B,stroke-width:2px;
    classDef sec fill:#ECFEFF,stroke:#0891B2,color:#164E63,stroke-width:1.5px;

    class U external;
    class EDGE edge;
    class ALB public;
    class A1,A2 app;
    class DB data;
    class IAM,AUDIT,MON,SECRETS,ENC,IAC sec;

    %% ---------- Subgraph styling ----------
    style AWS fill:#FAFAFA,stroke:#F59E0B,stroke-width:3px,color:#9A3412
    style VPC fill:#F8FBFF,stroke:#2563EB,stroke-width:3px,color:#1E3A8A
    style PUB fill:#F0FDF4,stroke:#10B981,stroke-width:2px,color:#047857
    style APPLAYER fill:#EFF6FF,stroke:#3B82F6,stroke-width:2px,color:#1D4ED8
    style DATA fill:#FDF4FF,stroke:#C026D3,stroke-width:2px,color:#A21CAF
    style AZA fill:#FFFFFF,stroke:#94A3B8,stroke-width:1.5px,color:#475569
    style AZB fill:#FFFFFF,stroke:#94A3B8,stroke-width:1.5px,color:#475569
    style SECOPS fill:#F8FAFC,stroke:#64748B,stroke-width:2px,color:#334155

    %% ---------- Link styling ----------
    linkStyle 0,1,2,3,4,5 stroke:#2563EB,stroke-width:3px,color:#1D4ED8
    linkStyle 6,7,8 stroke:#DC2626,stroke-width:2px,color:#B91C1C,stroke-dasharray:7 5

```

The primary architecture diagram is maintained as Mermaid source at:

`diagrams/architecture-v1.mmd`

This keeps the diagram version-controlled, editable, reviewable, and portable inside GitHub without relying on a separate binary design artifact.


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
