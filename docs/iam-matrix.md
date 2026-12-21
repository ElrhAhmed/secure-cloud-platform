# IAM access matrix

| Principal | Trust | Scope |
|---|---|---|
| EC2 instance profile | EC2 service | Get one synthetic S3 object. Bucket list, object write and delete are outside the grant. AWS-managed SSM permissions allow basic agent management and channel actions, including API actions that require wildcard resources. |
| DEV EC2 profile | Same workload role | Read the exact RDS-managed secret with AWSCURRENT. The host and approved administrators are trusted. STAGING and PROD omit the grant. |
| VPC Flow Logs | VPC Flow Logs service with account and regional flow-log ARN conditions | Create and describe the configured log group and streams, and publish to streams only in the destination group. DescribeLogGroups uses a resource wildcard. |
| Operator | Approved non-root AWS identity | Review and apply saved bootstrap and DEV plans, authorize SSM sessions and perform verification and teardown. Enforce the account allow-lists. |
| CloudTrail service | `cloudtrail.amazonaws.com` in the trail bucket policy, with `aws:SourceArn` set to the DEV trail | GetBucketAcl on the trail bucket and PutObject under `AWSLogs/<account>/` with bucket-owner-full-control. No identity role. |
| GitHub Actions | GitHub read-only workflow token | Check out source, run offline Terraform and scan IaC. No AWS access. |

The S3 endpoint policy permits a narrow set of requests to transit the gateway. Identity policy still governs whether the workload can use the requested S3 actions. See the [security model](security-model.md), [state access design](../terraform/README.md) and [verification guide](ACCEPTANCE_TESTS.md).
