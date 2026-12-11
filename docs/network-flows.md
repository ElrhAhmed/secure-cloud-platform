# Terraform network flows

| Source | Destination | Transport | Control |
|---|---|---|---|
| Internet | ALB | TCP 80, optional 443 | Public route via IGW and only internet-facing SG |
| ALB SG | App SG | TCP 8080 | Referenced SG rules in both directions of policy evaluation |
| App SG | Database SG | TCP 5432 with PostgreSQL TLS | Source and destination SG references |
| App SG | Regional S3 managed prefix list | TCP 443 | Gateway endpoint routes and restricted endpoint policy |
| App SG | Interface endpoint SG | TCP 443 | Private DNS with SG references in endpoint mode |
| App SG | Public AWS endpoints | TCP 443 | Optional private default routes via one NAT gateway |
| Host | Amazon-provided DNS | DNS | VPC resolver and private endpoint DNS |
| VPC Flow Logs service | CloudWatch Logs | AWS service API | Delivery role scoped to the log group |

Public subnets have explicit default routes to the Internet Gateway. Endpoints mode gives the private app subnets local VPC and S3 routes. NAT mode adds IPv4 default routes to the app subnets. Data subnets have local VPC routing for private traffic and no Internet or S3 gateway default route. All six subnets disable automatic public IPv4 assignment. Security groups are stateful, so response traffic for permitted connections requires no reciprocal client rule. Use [acceptance tests](ACCEPTANCE_TESTS.md) to verify effective paths.
