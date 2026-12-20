# Architecture

AtlasDesk runs a synthetic support application behind a public IPv4 ALB in AWS Paris. The [diagram](../diagrams/architecture-terraform.mmd) shows the DEV request path from the Internet to the isolated data tier. Outbound paths are described below.

| Tier | DEV | STAGING | PROD |
|---|---|---|---|
| VPC | 10.10.0.0/16 | 10.20.0.0/16 | 10.30.0.0/16 |
| Public A/B | 10.10.1.0/24, 10.10.2.0/24 | 10.20.1.0/24, 10.20.2.0/24 | 10.30.1.0/24, 10.30.2.0/24 |
| App A/B | 10.10.11.0/24, 10.10.12.0/24 | 10.20.11.0/24, 10.20.12.0/24 | 10.30.11.0/24, 10.30.12.0/24 |
| Data A/B | 10.10.21.0/24, 10.10.22.0/24 | 10.20.21.0/24, 10.20.22.0/24 | 10.30.21.0/24, 10.30.22.0/24 |

Public tables route to the Internet Gateway. The ALB terminates client HTTP or optional ACM-backed HTTPS and forwards HTTP on port 8080. Application instances sit in separate AZs, have no public IPv4 and accept traffic from the ALB security group. The RDS subnet group spans both data subnets. DEV RDS runs in one AZ and accepts PostgreSQL TLS from the app security group.

App route tables associate the S3 gateway endpoint, limiting access through it to the intended object, its list-authorization probe and the regional AL2023 repository. Default service egress uses private DNS and interface endpoints for SSM, SSM Messages and DEV Secrets Manager. The operator can explicitly select one zonal NAT gateway instead. That puts IPv4 default routes on app tables via public A and allows outbound HTTPS through NAT. Data subnets remain isolated in both profiles. [Network flows](network-flows.md) · [Connectivity decision](adr/ADR-013-network-and-identity.md)

EC2 obtains temporary credentials through an instance profile. DEV host-side diagnostics use the current RDS-managed secret. SSM provides approved administrative access. CloudWatch receives native service metrics, VPC Flow Logs and RDS PostgreSQL logs, and application logs remain on-host. DEV owns a multi-Region CloudTrail trail that writes management events to a dedicated private bucket. [Audit decision](adr/ADR-016-cloudtrail-management-events.md) Terraform uses a separate S3 state bucket. [IAM design](iam-matrix.md) · [SOC](soc/README.md) · [State design](../terraform/README.md)
