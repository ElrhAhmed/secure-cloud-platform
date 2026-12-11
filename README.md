# AtlasDesk — Secure AWS Cloud Infrastructure with Terraform

AtlasDesk is a three-tier AWS platform for a fictional help desk. A public load balancer provides one Internet entry point while application hosts, database access and object storage remain private. The application serves synthetic responses and exposes a health endpoint. Host-side checks demonstrate authorized S3 access and encrypted PostgreSQL connectivity.

## Architecture

```mermaid
flowchart TB
    Client[Internet client]
    Operator[Operator]
    subgraph Region["AWS Paris · eu-west-3"]
        subgraph VPC["DEV VPC · 10.10.0.0/16"]
            IGW[Internet Gateway]
            ALB["Application Load Balancer · public A and B"]
            subgraph A["Availability Zone A"]
                PublicA["Public A · 10.10.1.0/24"]
                AppA["Private app A · 10.10.11.0/24 · EC2"]
                DataA["Isolated data A · 10.10.21.0/24"]
            end
            subgraph B["Availability Zone B"]
                PublicB["Public B · 10.10.2.0/24"]
                AppB["Private app B · 10.10.12.0/24 · EC2"]
                DataB["Isolated data B · 10.10.22.0/24"]
            end
            RDS["Private RDS PostgreSQL · DEV Single-AZ"]
            Gateway["S3 gateway endpoint · app route tables"]
            Endpoints["PrivateLink · app A and B"]
            Flows[VPC Flow Logs]
        end
        S3[Private application S3]
        Systems[Systems Manager and SSM Messages]
        Secrets[RDS-managed Secrets Manager secret]
        Role[EC2 instance profile and IAM role]
        Metrics[CloudWatch metrics and Logs]
        State[Private versioned S3 state and lockfiles]
    end
    Client -->|HTTP or optional HTTPS| IGW --> ALB
    ALB -. placement .-> PublicA & PublicB
    ALB -->|HTTP 8080| AppA & AppB
    AppA & AppB -->|PostgreSQL TLS 5432| RDS
    RDS -. DB subnet group .-> DataA & DataB
    AppA & AppB -->|HTTPS| Gateway --> S3
    AppA & AppB -->|HTTPS| Endpoints --> Systems & Secrets
    AppA & AppB -. instance identity .-> Role
    RDS -. generates and rotates .-> Secrets
    Flows -. delivery role .-> Metrics
    ALB & AppA & AppB & RDS -. native metrics .-> Metrics
    Operator -. Session Manager .-> Systems
    Operator -. Terraform backend .-> State
```

Internet traffic reaches the ALB across two public subnets in Paris. It forwards HTTP on port 8080 to two private EC2 instances in different Availability Zones. PostgreSQL uses an isolated two-AZ subnet group and runs Single-AZ in DEV. The S3 gateway endpoint serves the fixture and the regional Amazon Linux package repository. Interface endpoints provide private access to Systems Manager, SSM Messages and DEV Secrets Manager. An approved single NAT gateway can replace the interface endpoints while keeping the S3 path intact. [Architecture and network flows](docs/architecture.md)

## Technology and security

| Technology | Role |
|---|---|
| Terraform and AWS provider | Modular infrastructure, repeatable environment configuration, account validation and pinned dependencies |
| VPC, ALB, EC2 and RDS | Segmented ingress, web and data tiers, with EC2 and PostgreSQL privately addressed |
| S3 and native Terraform S3 locking | Encrypted application storage and a separate versioned state bucket with per-environment lockfiles |
| IAM, Systems Manager and Secrets Manager | Temporary EC2 credentials, Session Manager access, exact S3 object permissions and RDS-managed credentials |
| CloudWatch and VPC Flow Logs | Target health, 5xx, CPU and network telemetry. Application logs remain on the hosts. |
| GitHub Actions and Checkov | Read-only repository CI with offline Terraform validation, native mocked plans and a strict IaC scan |

Security-group references permit ALB-to-app and app-to-database traffic. EC2 requires IMDSv2. EBS, RDS and S3 are encrypted at rest. S3 disables ACLs, blocks public access and enforces HTTPS. The DEV database diagnostic is root-only and verifies the RDS hostname and CA. Persistent environments omit the master-secret grant. [Security design](docs/security-model.md) · [IAM matrix](docs/iam-matrix.md)

## Terraform layout

```text
.
├── .github/workflows/       CI
├── application/            Python demo, host diagnostics and systemd
├── diagrams/               Current architecture source
├── docs/                   Design, operations and acceptance
├── evidence/               Verification status and sanitized observations
├── policy/                 Checkov policy and review process
├── scripts/                Offline validation
└── terraform/
    ├── bootstrap/          Private state bucket
    ├── environments/       DEV, STAGING and PROD roots and tests
    └── modules/            Shared platform and service modules
```

| Root | Network or scope | Lifecycle |
|---|---|---|
| Bootstrap | Separate local state | Operator creates the versioned remote state bucket first |
| DEV | `10.10.0.0/16` | Temporary deployment, small nodes, Single-AZ RDS, bounded log retention |
| STAGING | `10.20.0.0/16` | Undeployed reference, larger nodes and database deletion protection |
| PROD | `10.30.0.0/16` | Undeployed reference with Multi-AZ RDS and longer backup retention |

The workload roots share one modular composition and lock the AWS provider at 6.75.0. Independent state keys and VPCs provide separation within a shared account. [State and environment design](terraform/README.md)

## Validate, deploy and remove

On a credential-free terminal with Terraform 1.17.3, Python and Checkov 3.2.497:

```bash
scripts/check-repository.sh
for root in bootstrap dev staging prod; do
  scripts/terraform-offline.sh "$root"
done
checkov --directory terraform --framework terraform --skip-download --compact
```

See the [verification record](evidence/README.md) for observed checks. Any unresolved Checkov finding requiring remediation blocks deployment. Provider-backed verification, CI results and Terraform deployment evidence are pending.

The operator confirms Paris service eligibility, quotas, credits and a reviewed cost estimate, then applies the separate bootstrap and one complete DEV plan. Acceptance covers both ALB targets, IAM allowed/denied cases, private database TLS, state locking, flow logs and recovery. Keep DEV under 24 hours. The planning allowance is about $10 in credits for the modeled usage, with a $30 ceiling and zero out-of-pocket spending. Remove DEV before retiring its state backend. Verify workload inventory and delayed Billing separately.

[Deployment](docs/DEPLOYMENT.md) · [Acceptance tests](docs/ACCEPTANCE_TESTS.md) · [Cost model](docs/cost-strategy.md) · [Teardown](docs/TEARDOWN.md)

## Operational trade-offs

DEV uses fixed application hosts, a Single-AZ database and HTTP at the public edge unless an existing matching ACM certificate is configured. ALB-to-target traffic uses HTTP. The DEV diagnostic relies on a privileged RDS credential and a trusted host. A persistent workload needs a dedicated SQL identity. Local application logs and short Flow Logs retention require timely evidence collection. The available telemetry covers operational and network behavior. Management API audit and actor attribution are outside this scope. [SOC playbook](docs/soc/README.md) · [Recovery](docs/runbooks/README.md) · [Decisions](docs/adr/ADR-011-terraform-first-scope.md)
