# AtlasDesk — Secure AWS Cloud Infrastructure with Terraform

AtlasDesk is a three-tier AWS platform for a fictional help desk. A public load balancer provides one Internet entry point while application hosts, database access and object storage remain private. The application serves synthetic responses and exposes a health endpoint. Host-side checks demonstrate authorized S3 access and encrypted PostgreSQL connectivity.

## Architecture

```mermaid
flowchart TB
    Users["Internet users"]
    subgraph VPC["DEV VPC · AWS Paris · two Availability Zones"]
        ALB["Public tier · Application Load Balancer"]
        App["Private app tier · two EC2 instances"]
        DB["Isolated data tier · RDS PostgreSQL"]
        ALB -->|HTTP 8080| App
        App -->|PostgreSQL TLS 5432| DB
    end
    Users -->|HTTP or optional HTTPS| ALB
```

The ALB spans two public subnets and sends requests to one private EC2 instance in each Availability Zone. DEV uses one PostgreSQL instance in an isolated database tier. The diagram shows the incoming request path. [Subnet layout and network flows](docs/architecture.md)

### Where is the NAT gateway?

DEV defaults to `connectivity_mode = "endpoints"`. The EC2 instances reach the AWS services they need through dedicated VPC endpoints. The public ALB accepts incoming requests through the Internet Gateway. A NAT gateway is only needed for the optional outbound path.

| Outbound traffic from EC2 | Route |
|---|---|
| S3 fixture and Amazon Linux packages | S3 gateway endpoint in both modes |
| Systems Manager and Secrets Manager | PrivateLink interface endpoints in the default mode |
| Outbound HTTPS in NAT mode | One NAT gateway in public subnet A, then the Internet Gateway |

Setting `connectivity_mode = "nat"` replaces the interface endpoints with a single NAT gateway and an Elastic IP. Both app subnets share that gateway for outbound HTTPS. The database subnets stay isolated. Confirm service eligibility and cost before choosing a profile. [Connectivity decision](docs/adr/ADR-013-network-and-identity.md) · [Cost model](docs/cost-strategy.md)

## Technology and security

| Technology | Role |
|---|---|
| Terraform and AWS provider | Modular infrastructure, repeatable environment configuration, account validation and pinned dependencies |
| VPC, ALB, EC2 and RDS | Segmented ingress, web and data tiers, with EC2 and PostgreSQL privately addressed |
| S3 and native Terraform S3 locking | Encrypted application storage and a separate versioned state bucket with per-environment lockfiles |
| IAM, Systems Manager and Secrets Manager | Temporary EC2 credentials, Session Manager access, exact S3 object permissions and RDS-managed credentials |
| CloudWatch, VPC Flow Logs and RDS logs | Target health, 5xx, CPU, network and PostgreSQL telemetry. Application logs remain on the hosts. |
| CloudTrail | One multi-Region management-events trail owned by DEV, with log file validation and a dedicated private, encrypted, versioned bucket |
| GitHub Actions and Checkov | Read-only repository CI with offline Terraform validation, native mocked plans and a strict IaC scan |

Security-group references permit ALB-to-app and app-to-database traffic. EC2 requires IMDSv2. EBS, RDS and S3 are encrypted at rest. RDS and the ALB keep deletion protection on outside DEV. S3 disables ACLs, blocks public access and enforces HTTPS. The DEV database diagnostic is root-only and verifies the RDS hostname and CA. Persistent environments omit the master-secret grant. [Security design](docs/security-model.md) · [IAM matrix](docs/iam-matrix.md)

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
| DEV | `10.10.0.0/16` | Temporary deployment, small nodes, Single-AZ RDS, bounded log retention, the account's CloudTrail trail |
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

See the [verification record](evidence/README.md) for observed checks. Checkov reports no failures. Every skipped check is justified in the [policy register](policy/README.md). Any new unresolved finding blocks deployment. Live Terraform deployment evidence is pending. [Deploy readiness](docs/DEPLOY-READINESS.md)

The operator confirms Paris service eligibility, quotas, credits and a reviewed cost estimate, then applies the separate bootstrap and one complete DEV plan. Acceptance covers both ALB targets, IAM allowed/denied cases, private database TLS, state locking, flow logs and recovery. Keep DEV under 24 hours. The planning allowance is about $10 in credits for the modeled usage, with a $30 ceiling and zero out-of-pocket spending. Remove DEV before retiring its state backend. Verify workload inventory and delayed Billing separately.

[Deployment](docs/DEPLOYMENT.md) · [Acceptance tests](docs/ACCEPTANCE_TESTS.md) · [Cost model](docs/cost-strategy.md) · [Teardown](docs/TEARDOWN.md)

## Operational trade-offs

DEV uses fixed application hosts, a Single-AZ database and HTTP at the public edge unless an existing matching ACM certificate is configured. ALB-to-target traffic uses HTTP. The DEV diagnostic relies on a privileged RDS credential and a trusted host. A persistent workload needs a dedicated SQL identity. Local application logs and short Flow Logs retention require timely evidence collection. The available telemetry covers operational and network behavior, and CloudTrail records management API calls with actor attribution. Data-plane reads and managed threat detection are outside this scope. DEV teardown removes the trail logs, so export evidence first. [SOC playbook](docs/soc/README.md) · [CloudTrail decision](docs/adr/ADR-016-cloudtrail-management-events.md) [Recovery](docs/runbooks/README.md) · [Decisions](docs/adr/ADR-011-terraform-first-scope.md)
