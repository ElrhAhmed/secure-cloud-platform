# Secure Three-Tier AWS Platform with Terraform

[![Terraform checks](https://github.com/ElrhAhmed/secure-cloud-platform/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/ElrhAhmed/secure-cloud-platform/actions/workflows/terraform-ci.yml)

A production-style web platform on AWS, built entirely with Terraform. A public Application Load Balancer is the only Internet-facing component. The application servers and the PostgreSQL database stay private, every layer is encrypted, and access is granted through IAM roles instead of keys or SSH.

The workload is AtlasDesk, a small Python help-desk service that returns which node handled the request, plus diagnostics that prove the security controls from inside the network.

## Architecture

```mermaid
flowchart TB
    User(["Internet"])

    subgraph VPC["VPC 10.10.0.0/16 · eu-west-3 (Paris)"]
        direction TB
        subgraph AZA["Availability Zone A"]
            PubA["Public subnet<br/>ALB node · NAT gateway"]
            AppA["App subnet<br/>EC2 app_a"]
            DataA["Data subnet<br/>RDS PostgreSQL"]
        end
        subgraph AZB["Availability Zone B"]
            PubB["Public subnet<br/>ALB node · NAT gateway"]
            AppB["App subnet<br/>EC2 app_b"]
            DataB["Data subnet<br/>(Multi-AZ standby)"]
        end
        S3E["S3 gateway endpoint"]
    end

    S3[("S3 bucket")]

    User -->|"HTTP 80 / HTTPS 443"| PubA & PubB
    PubA -->|"HTTP 8080"| AppA
    PubB -->|"HTTP 8080"| AppB
    AppA & AppB -->|"PostgreSQL 5432 · TLS"| DataA
    AppA -.->|"outbound HTTPS"| PubA
    AppB -.->|"outbound HTTPS"| PubB
    AppA & AppB --> S3E --> S3
```

| Tier | Subnets | Inbound from | Route to the Internet |
|---|---|---|---|
| Public | `10.10.1.0/24`, `10.10.2.0/24` | Internet on 80/443 (ALB only) | Internet Gateway |
| Application | `10.10.11.0/24`, `10.10.12.0/24` | ALB security group on 8080 | NAT gateway in the same AZ |
| Data | `10.10.21.0/24`, `10.10.22.0/24` | App security group on 5432 | None |

**Request path:** the ALB receives traffic in both AZs and forwards it to a healthy instance, health-checking `GET /healthz`. **Outbound path:** each app subnet leaves through the NAT gateway in its own AZ, so losing one zone does not cut outbound access for the other. S3 traffic uses the free gateway endpoint and never crosses the NAT. **Data path:** the instances connect to PostgreSQL over TLS with full certificate and hostname verification.

## Security controls

| Area | Control |
|---|---|
| Network | Three subnet tiers per AZ. Security groups reference each other, not IP ranges, so traffic must pass through every tier in order. The data tier has no route out of the VPC. |
| Compute | No public IPs, no SSH and no key pairs. Admin access is through SSM Session Manager only. IMDSv2 is enforced, and the web process is blocked from the metadata service by systemd. |
| Identity | The EC2 role can read exactly one S3 object, use Session Manager and read the database secret. Everything else, including listing the bucket, is denied. |
| Secrets | RDS generates the master password and stores it in Secrets Manager. Terraform never sees it, and it never appears in state or code. |
| Database | Private, encrypted at rest, `rds.force_ssl` on, IAM authentication enabled, logs exported to CloudWatch. |
| Storage | All buckets block public access, disable ACLs, deny non-TLS requests and use encryption with versioning. |
| Edge | HTTPS with a TLS 1.3 policy and HTTP→HTTPS redirect when a certificate is supplied. Invalid headers are dropped. |
| Audit | Multi-Region CloudTrail with log file validation, written to its own private bucket. |
| Monitoring | VPC Flow Logs for all traffic, and CloudWatch alarms for target health, ALB 5xx, EC2 CPU and RDS CPU. |
| Terraform | Remote state in a versioned, encrypted S3 bucket with native locking. The provider and backend refuse any AWS account other than the expected one. |

## Evidence

Each screenshot below was taken from the deployed platform. Account identifiers are redacted.

| | |
|---|---|
| **Terraform apply**<br/>![Terraform apply](screenshots/01-terraform-apply.png) | **Application through the ALB**<br/>![ALB response](screenshots/02-alb-response.png) |
| **Two healthy targets in two AZs**<br/>![Target health](screenshots/03-target-health.png) | **Private instances, IMDSv2 required**<br/>![EC2 instances](screenshots/04-ec2-private.png) |
| **VPC resource map**<br/>![VPC resource map](screenshots/05-vpc-resource-map.png) | **NAT gateway per AZ**<br/>![NAT gateways](screenshots/06-nat-gateways.png) |
| **Session Manager diagnostics: DB over TLS, S3 allowed, S3 list denied**<br/>![Diagnostics](screenshots/07-ssm-diagnostics.png) | **Private, encrypted RDS**<br/>![RDS](screenshots/08-rds-private.png) |
| **Anonymous S3 access denied**<br/>![S3 denied](screenshots/09-s3-anonymous-denied.png) | **CloudWatch alarms**<br/>![Alarms](screenshots/10-cloudwatch-alarms.png) |
| **Rejected traffic in VPC Flow Logs**<br/>![Flow Logs](screenshots/11-flow-logs-reject.png) | **CloudTrail records the operator's API calls**<br/>![CloudTrail](screenshots/12-cloudtrail.png) |

## Repository layout

```text
.
├── application/          Python web service, diagnostics, systemd units, cloud-init template
├── scripts/              Offline validation used locally and in CI
└── terraform/
    ├── bootstrap/        S3 bucket for remote state (applied once, local state)
    ├── main.tf           Root configuration composing the modules
    ├── variables.tf      Sizing, network range, connectivity mode, deletion protection
    ├── tests/            Native Terraform tests with a mocked AWS provider
    └── modules/
        ├── network/      VPC, subnets, routes, NAT gateways, VPC endpoints
        ├── security-groups/
        ├── load-balancer/
        ├── compute/
        ├── database/
        ├── storage/
        ├── iam/
        ├── monitoring/
        └── audit/
```

The root is parameterized. The defaults deploy a small, fully destroyable stack. Setting `deletion_protection = true`, `db_multi_az = true` and larger instance sizes turns it into a production profile, and a second environment is a separate state key with its own variables file.

## Deploy

Requirements: Terraform ≥ 1.10, AWS CLI v2, the Session Manager plugin, and a non-root AWS profile.

```bash
export AWS_PROFILE=<profile> AWS_REGION=eu-west-3
export TF_VAR_expected_account_id=<12-digit account id>

# 1. Remote state bucket
terraform -chdir=terraform/bootstrap init
terraform -chdir=terraform/bootstrap apply
bucket="$(terraform -chdir=terraform/bootstrap output -raw state_bucket_name)"

# 2. Platform
cd terraform
curl -fsS https://truststore.pki.rds.amazonaws.com/eu-west-3/eu-west-3-bundle.pem -o rds-ca.pem
export TF_VAR_rds_ca_bundle="$(cat rds-ca.pem)"
printf 'bucket = "%s"\nregion = "eu-west-3"\nallowed_account_ids = ["%s"]\n' "$bucket" "$TF_VAR_expected_account_id" > backend.s3.tfbackend
terraform init -backend-config=backend.s3.tfbackend
terraform plan -out=platform.tfplan
terraform apply platform.tfplan
terraform output -json inventory
```

Verify from inside the network:

```bash
curl "http://$(terraform output -json inventory | jq -r .alb_dns)/healthz"
aws ssm start-session --target <instance-id>
sudo /opt/atlasdesk/diagnose.py database   # TLS connection with the managed secret
sudo /opt/atlasdesk/diagnose.py s3         # allowed: read the one permitted object
sudo /opt/atlasdesk/diagnose.py s3-deny    # denied: list the bucket
```

Tear down with `terraform destroy` in `terraform/`. The state bucket is protected by `prevent_destroy` and is removed separately.

## Testing and CI

Every pull request runs three jobs in GitHub Actions without AWS credentials:

- **Repository checks:** `terraform fmt`, shell and Python syntax, application unit tests, and a scan for secrets and state files.
- **Terraform:** `init`, `validate` and native `terraform test` for the platform and the state bucket, against a mocked AWS provider. The suite checks subnet isolation, routing per connectivity mode, IAM scope, encryption, the user-data size limit and cross-module wiring.
- **Checkov:** static security scan with zero failed checks. Each accepted exception is justified inline next to the resource.

```bash
scripts/check-repository.sh
scripts/terraform-offline.sh platform
```

## Design decisions

- **One NAT gateway per AZ.** A shared NAT gateway would make AZ A a single point of failure for outbound traffic and add cross-AZ charges. Setting `connectivity_mode = "endpoints"` replaces the NAT gateways with interface endpoints for SSM and Secrets Manager, for workloads that need no Internet access.
- **Managed database credentials.** `manage_master_user_password` keeps the password out of Terraform entirely and lets RDS rotate it.
- **SSE-S3 instead of KMS customer-managed keys, and no WAF.** Both are standard hardening steps for production. They were left out to keep the lab inexpensive, and Checkov records each exception inline.
- **Destroyable by default.** RDS runs Single-AZ and deletion protection is off, so the whole stack is created and removed in one step. Both are single variables to change for a long-lived deployment.
