# Security model

Outer trust terminates at the public ALB. Its allowed ports follow the configured listener mode. Separate SGs constrain target, database and service endpoint reachability. The default VPC security group is closed. Instances have IMDSv2, no public IP, encrypted GP3 and an SSM profile. Route tables and security groups address different layers of the traffic path.

S3 buckets use ACL-disabled ownership, all public-access blocks, encryption, versioning and an HTTPS-only resource policy. Workload S3 authorization is an exact object grant. The gateway endpoint policy additionally permits regional Amazon Linux package retrieval and allows the own-bucket list request to reach S3 for an identity denial test. It grants no identity permissions by itself. ARN patterns for bucket objects and repository buckets sit outside the workload identity policy.

PostgreSQL requires TLS and the diagnostic verifies the RDS hostname. Its RDS-managed credential is scoped to the current secret version and restricted to DEV by configuration. That credential remains privileged on the host. Approved SSM administrators and the EC2 identity are trusted with the diagnostic. Moving to a dedicated SQL identity is a requirement for any persistent data-bearing deployment.

Alarms, flow records and configuration checks cover selected availability, connectivity and policy failures. Flow records lack payloads, AWS management API history and reliable human actor attribution. See the [SOC procedures](soc/README.md).
