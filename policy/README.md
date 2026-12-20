# Infrastructure security review

Run the same source scan used by CI on a credential-free terminal with Checkov 3.2.497.

```bash
checkov --directory terraform --framework terraform --skip-download --compact
```

The scan fails its CI job when it reports unresolved failures. Review each finding by check ID, severity, resource address and effective configuration. Fix issues in Terraform and rerun the scan. A finding may only be skipped with an inline `checkov:skip` comment on the affected resource, a one-line justification and an entry in the register below. A skip never replaces an existing control.

## Scan status

The scan passes with 0 failed checks. The first full review found 24 failures on `main`. Eight were remediated in code:

| Check | Remediation |
|---|---|
| CKV_AWS_161 | RDS IAM database authentication enabled. Password authentication through the managed secret remains the DEV diagnostic path. |
| CKV_AWS_129 | RDS exports `postgresql` and `upgrade` logs to Terraform-managed log groups with the environment retention. |
| CKV_AWS_126 | EC2 detailed monitoring enabled. |
| CKV_AWS_135 | EC2 EBS optimization declared. It is the default for t3 at no extra cost. |
| CKV2_AWS_61 (application bucket) | Noncurrent versions expire after 30 days and incomplete multipart uploads are aborted after 7 days. |
| CKV2_AWS_61 (state bucket) | Current state never expires. Noncurrent versions are kept for 90 days, the newest 10 per key are always kept, expired lockfile delete markers are removed and incomplete uploads are aborted after 7 days. |
| CKV_AWS_293 | Deletion protection is an explicit root input, false in DEV and true in STAGING and PROD. A variable validation rejects false outside DEV. The inline skip covers the DEV path only. |

## Skip register

Owner: platform operator. Review date: 2027-03-31, or earlier before any persistent or data-bearing deployment. Checkov counts one skip per module instance, so the skipped total is larger than the number of entries.

| Check | Resource | Justification | Compensating control |
|---|---|---|---|
| CKV_AWS_145 | State bucket, application bucket, CloudTrail bucket | SSE-S3 (AES256) is used. A KMS customer managed key adds monthly and request cost outside the lab budget. | Encryption at rest, TLS-only bucket policies, public access blocks |
| CKV_AWS_144 | State bucket, application bucket, CloudTrail bucket | Cross-region replication doubles storage and transfer for a single-Region lab. | Versioning, encrypted offline state copy, short DEV lifetime |
| CKV_AWS_18 | State bucket, application bucket, CloudTrail bucket | Server access logging needs a further log bucket. Logging the trail bucket into itself would recurse. | CloudTrail management events, controlled S3 allow/deny tests |
| CKV2_AWS_62 | State bucket, application bucket, CloudTrail bucket | No consumer exists for S3 event notifications. | CloudTrail management events |
| CKV_AWS_158 | Flow Logs and RDS log groups | CloudWatch Logs uses AWS-owned encryption. A KMS customer managed key adds cost. | Encryption at rest by default, bounded retention |
| CKV_AWS_338 | RDS log groups | Retention follows the environment profile (DEV 3 days). One-year retention is not needed for disposable data. | Evidence is captured before teardown |
| CKV_AWS_157 | RDS instance | Multi-AZ is a profile input. PROD sets it to true. DEV and STAGING run Single-AZ for cost. | Automated backups, PROD test asserts Multi-AZ |
| CKV_AWS_353 | RDS instance | Performance Insights adds cost and is not required for a synthetic workload. | RDS CPU alarm, basic metrics, exported PostgreSQL logs |
| CKV_AWS_118 | RDS instance | Enhanced Monitoring adds an IAM role and CloudWatch Logs ingestion. | Basic RDS metrics and alarms |
| CKV_AWS_293 | RDS instance | DEV is disposable and passes false. STAGING and PROD pass true. | Variable validation and root tests for STAGING and PROD |
| CKV2_AWS_28 | Public ALB | AWS WAF has hourly and per-rule charges. The ALB serves synthetic data only. | Single HTTP(S) listener, invalid header dropping, strictest desync mitigation, private targets |
| CKV_AWS_91 | Public ALB | Access logs need a dedicated bucket with an ELB delivery policy. | ALB metrics and alarms, VPC Flow Logs |
| CKV_AWS_378 | Target group | TLS terminates at the ALB. Targets are private, reachable only from the ALB security group and hold no certificate. | Security-group references, private subnets, optional HTTPS listener |
| CKV2_AWS_5 | Tier security groups | False positive. The groups are attached in other modules. | Root test `control_wiring` asserts no unattached group |
| CKV2_AWS_11 | VPC | False positive. The Flow Log is declared in the monitoring module. | Root test `control_wiring` asserts an ALL-traffic Flow Log on the VPC |
| CKV_AWS_35 | CloudTrail trail | SSE-S3 is used for log files. A KMS customer managed key adds cost. | Encrypted, versioned, private bucket with a source-scoped policy and log file validation |
| CKV_AWS_252 | CloudTrail trail | No SNS consumer exists for delivery notifications. | Operator reviews delivery status during acceptance |
| CKV2_AWS_10 | CloudTrail trail | CloudWatch Logs delivery is a second paid copy of the events. | Event history and S3 log files with validation |

## Documented trade-offs

| Facility | Documented trade-off to evaluate during triage |
|---|---|
| Public ALB | HTTP serves only synthetic data. An existing matching certificate enables HTTPS and redirects. Targets receive HTTP. |
| Telemetry | VPC Flow Logs and RDS logs are centralized, and application logs stay on EC2. CloudTrail records management events for DEV. Managed threat detection is excluded. |
| DEV lifecycle | The fixture and trail buckets are disposable and DEV skips the final RDS snapshot. Remote state and persistent profiles have retention protections. |
| IAM | SSM uses the AWS managed agent policy. Flow Logs uses stream wildcards limited to the designated log group and resource-wide DescribeLogGroups. |
| Managed encryption | Encryption uses AWS-managed options to avoid dedicated KMS key charges in the lab. |

Native Terraform tests and repository guards complement the scan. CI has read-only GitHub access and no AWS deployment identity.
