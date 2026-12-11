# Infrastructure security review

Run the same source scan used by CI on a credential-free terminal with Checkov 3.2.497.

```bash
checkov --directory terraform --framework terraform --skip-download --compact
```

The scan fails its CI job when it reports unresolved failures. Review each finding by check ID, severity, resource address and effective configuration. Fix issues in Terraform and rerun the scan. Any scoped exception needs an owner, rationale, compensating control and review date. No code-level exceptions are configured.

| Facility | Documented trade-off to evaluate during triage |
|---|---|
| Public ALB | HTTP serves only synthetic data. An existing matching certificate enables HTTPS and redirects. Targets receive HTTP. |
| Telemetry | VPC Flow Logs are centralized, and application logs stay on EC2. API audit and managed threat detection are excluded. |
| DEV lifecycle | The fixture bucket is disposable and DEV skips the final RDS snapshot. Remote state and persistent profiles have retention protections. |
| IAM | SSM uses the AWS managed agent policy. Flow Logs uses stream wildcards limited to the designated log group and resource-wide DescribeLogGroups. |
| Managed encryption | Encryption uses AWS-managed options to avoid dedicated KMS key charges in the lab. |

The first Checkov run and review are pending. Native Terraform tests and repository guards complement the scan. CI has read-only GitHub access and no AWS deployment identity.
