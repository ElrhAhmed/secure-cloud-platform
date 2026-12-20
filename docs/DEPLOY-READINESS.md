# Deploy readiness

Status as of 2026-12-20: the repository is ready for a reviewed DEV deployment. Every offline check passes: repository guards, `terraform validate` and native tests for all four roots, and Checkov with 0 failed checks. Nothing has been applied. Read-only plans for bootstrap and DEV succeeded against the target account, and the read-only preflight checks found no blockers. The remaining risks below still need to be checked on deploy day, before the first `terraform apply`.

## What changed

| Area | Change | Why it matters for deployment |
|---|---|---|
| Tests | The DEV network test compared an object with a map. Both sides are now maps. | The DEV suite failed, so CI could not go green. |
| RDS | IAM database authentication is enabled. `postgresql` and `upgrade` logs export to log groups declared in Terraform with the environment's retention. | If the log groups were missing, RDS would create them outside state with no retention, and they would survive teardown. |
| EC2 | Detailed monitoring is on and EBS optimization is declared. | One-minute metrics for triage. EBS optimization is the t3 default at no cost. |
| EC2 user data | A precondition rejects compressed user data above the 16 KiB EC2 limit. | Uncompressed, the bootstrap script is 16.6 KB, already over the limit. Gzipped it is 8.8 KB. Any growth now fails at plan time instead of at launch. |
| S3 lifecycle | Application bucket: noncurrent versions expire after 30 days. State bucket: current state never expires, noncurrent versions are kept for 90 days with the newest 10 per key always kept, and expired lockfile delete markers are removed. All buckets abort incomplete uploads after 7 days. | Bounds storage growth without weakening state recovery. |
| Deletion protection | A required root input for RDS and the ALB: false in DEV, true in STAGING and PROD. A validation rejects false outside DEV. | A persistent environment cannot be destroyed by accident. DEV teardown still works in one plan. |
| CloudTrail | One multi-Region management-events trail, owned by DEV, with log file validation and a dedicated private, encrypted, versioned bucket. The trail waits for the bucket policy. See [ADR-016](adr/ADR-016-cloudtrail-management-events.md). | Control-plane actions, including IAM changes, are attributable. Without the explicit dependency, trail creation can fail bucket-policy validation. |
| Root outputs | A `controls` output reports deletion protection, Multi-AZ, Flow Log coverage, security-group attachment and trail settings. | The operator can compare the plan and apply output with the reviewed profile. Tests assert it per environment. |
| Tests added | Trail and bucket policy, RDS log exports, state lifecycle, user-data limit, the AL2023 public-parameter AMI path, cross-module wiring and the per-environment protection profile. | DEV runs 16 tests, STAGING 3, PROD 2 and bootstrap 1. |

## Checkov skips

Checkov 3.2.497 reports 166 passed, 0 failed and 58 skipped. Each skip is an inline `checkov:skip` comment with a one-line reason. The [policy register](../policy/README.md) also records the compensating control and the review date. Skipped counts are per module instance, so 58 skips come from the 18 checks below.

| Check | Resources | Reason |
|---|---|---|
| CKV_AWS_145 | State, application and trail buckets | SSE-S3 is used. A KMS customer managed key adds cost. |
| CKV_AWS_144 | State, application and trail buckets | Cross-region replication doubles storage for a single-Region lab. |
| CKV_AWS_18 | State, application and trail buckets | Server access logging needs a further log bucket. |
| CKV2_AWS_62 | State, application and trail buckets | No consumer for S3 event notifications. |
| CKV_AWS_158 | Flow Logs and RDS log groups | AWS-owned encryption is used. A KMS customer managed key adds cost. |
| CKV_AWS_338 | RDS log groups | Retention follows the profile, 3 days in DEV. |
| CKV_AWS_157 | RDS | Multi-AZ is on in PROD only, for cost. |
| CKV_AWS_353 | RDS | Performance Insights adds cost. |
| CKV_AWS_118 | RDS | Enhanced Monitoring adds a role and log ingestion. |
| CKV_AWS_293 | RDS | DEV is disposable. STAGING and PROD are enforced true by validation and tests. |
| CKV2_AWS_28 | ALB | AWS WAF is charged hourly and per rule. |
| CKV_AWS_91 | ALB | Access logs need a dedicated bucket. Metrics and Flow Logs are used instead. |
| CKV_AWS_378 | Target group | TLS ends at the ALB. Targets are private and only reachable from the ALB. |
| CKV2_AWS_5 | Security groups | False positive: attached in other modules. Asserted by the `control_wiring` test. |
| CKV2_AWS_11 | VPC | False positive: the Flow Log is in the monitoring module. Asserted by the `control_wiring` test. |
| CKV_AWS_35 | CloudTrail | SSE-S3 on the trail bucket. A KMS customer managed key adds cost. |
| CKV_AWS_252 | CloudTrail | No SNS consumer for delivery notifications. |
| CKV2_AWS_10 | CloudTrail | CloudWatch Logs delivery would be a second, paid copy. |

## Read-only plan results

On 2026-12-20, read-only plans ran against the target account under the approved non-root operator identity. Bootstrap used local state. DEV used a temporary local backend that was removed afterwards. No plan file was saved, no state was written and nothing was applied.

| Root | Result |
|---|---|
| Bootstrap | `Plan: 7 to add, 0 to change, 0 to destroy.` No errors or warnings. |
| DEV (default endpoint mode, trail enabled) | `Plan: 81 to add, 0 to change, 0 to destroy.` No errors or warnings. |

The read-only preflight checks found:

| Check | Result |
|---|---|
| Availability Zones | Three AZs available. The plan selected `eu-west-3a` and `eu-west-3b`, and `t3.micro` is offered in all three. |
| AMI | The AL2023 x86_64 public parameter resolved to an available image marked free-tier eligible. |
| PostgreSQL | Versions 16.11 to 16.16 are offered on `db.t4g.micro` with gp3. Engine `16` alone resolves to the AWS default minor version. |
| VPC endpoints | The S3 gateway and the SSM, SSM Messages and Secrets Manager interface services are available in all three AZs. |
| CloudTrail | No existing trail in the account, so the DEV trail is the free first copy of management events. |
| Name collisions | No `atlasdesk-` IAM roles, RDS instances or log groups, and no bucket matching a Terraform-managed name. |

One leftover S3 bucket from the earlier manual labs remains. It does not collide with any Terraform name, but teardown will not remove it. See [pre-deploy cleanup](#pre-deploy-cleanup).

## Remaining risks

Mocked plans prove configuration logic, not that AWS will accept it in a given account. Each row names the read-only check that settles the risk.

| Risk | Why tests cannot catch it | Check before apply | If it fails |
|---|---|---|---|
| Free Plan service or action restrictions on interface endpoints, NAT, RDS gp3, CloudTrail or Secrets Manager | Eligibility is account-specific | Billing console, Free Tier page and the [cost gate](cost-strategy.md) | Stop. Use the other connectivity mode only if it is confirmed eligible. |
| PostgreSQL 16 on `db.t4g.micro` in Paris | The engine value `16` resolves to the AWS default minor version only at create time | `aws rds describe-orderable-db-instance-options --engine postgres --db-instance-class db.t4g.micro` filtered to `16.` | Pin an offered minor version in `TF_VAR_db_engine_version`. |
| `t3.micro` capacity in both selected AZs | Capacity is regional and changes over time | `aws ec2 describe-instance-type-offerings --location-type availability-zone` | Pin two other offered AZs in `TF_VAR_availability_zones`. |
| AMI drift | The public parameter moves to newer images, and `user_data_replace_on_change` replaces hosts on a later plan | Resolve once and pin `TF_VAR_ami_id`, as in the [deployment guide](DEPLOYMENT.md) | Keep the pinned value for the whole DEV lifetime. |
| An existing trail makes this one a paid copy | Account state | `aws cloudtrail describe-trails --include-shadow-trails` | Set `TF_VAR_enable_audit_trail=false` and rely on the existing trail. |
| Name collisions with earlier manual labs or other owners | IAM, RDS, log group and S3 names are fixed per environment, and S3 names are global | List `atlasdesk-` roles and buckets, `describe-db-instances` for `atlasdesk-dev`, and log groups under `/aws/rds/instance/atlasdesk-dev/` and `/atlasdesk/dev/` | Remove leftovers through their original process. If a bucket name is owned by another account, creation fails safely. Stop for review. |
| Operator permissions | Tests run without credentials | IAM Policy Simulator for the operator principal: EC2, ELB, RDS, IAM `CreateRole` and `PassRole`, S3, CloudTrail `CreateTrail`, Logs, CloudWatch, SSM and Secrets Manager | Fix permissions first. A partial apply costs time and money. |
| Session Manager registration | Depends on the SSM Agent in the AMI. Agents from 3.3.40.0 onward need only the `ssm` and `ssmmessages` endpoints. | After apply, the instance appears in Fleet Manager within about 10 minutes | Check the agent version in cloud-init output. If needed, add an `ec2messages` endpoint, at extra hourly cost. |
| Package install through the S3 gateway | The AL2023 repository bucket name and package names are external | `cloud-init status --long` and `journalctl -u atlasdesk-tools.service` | The web service still runs. Only the database and S3 diagnostics need the packages. |
| CloudTrail final delivery during teardown | Timing race between trail deletion and bucket deletion | None in advance | Review and apply a fresh destroy plan if bucket deletion reports `BucketNotEmpty`. |
| Audit evidence lost at teardown | The DEV trail bucket is disposable | Export log files and digests before teardown | Event history still keeps 90 days of management events at no charge. |
| Billing lag | Charges appear up to a day later | Budget alert below | Recheck Billing after 24 to 48 hours. |

## Prerequisites

### Tools

| Tool | Version | Purpose |
|---|---|---|
| Terraform | 1.17.3 (CI pin) | All roots. `required_version` allows 1.10 or later and below 2.0. |
| AWS provider | 6.75.0, locked with checksums in each `.terraform.lock.hcl` | Installed by `terraform init -lockfile=readonly` |
| AWS CLI | v2 | Preflight, verification and teardown checks |
| Session Manager plugin | Current | `aws ssm start-session` |
| jq, OpenSSL, curl | Distribution versions | Inventory parsing, CA bundle inspection and download |
| Python | 3.12 or later | Repository checks |
| Checkov | 3.2.497 | IaC scan, the same version as CI |

### AWS account checks

1. Operator identity: an approved non-root principal with MFA, using its named profile. Confirm the account ID independently in the console and set `TF_VAR_expected_account_id`. Both the provider and the backend reject any other account.
2. Region: `eu-west-3`, with two available AZs that offer `t3.micro`.
3. Plan and credits: Free Plan status, credit balance and expiry, and confirmed eligibility for every service in the [cost gate](cost-strategy.md).
4. Existing assets: no CloudTrail trail recording management events (or the trail disabled here), and no leftover `atlasdesk-` IAM roles, buckets, RDS instances or log groups.
5. Quotas: VPCs, Elastic IPs (NAT mode only), interface endpoints and RDS instances in Paris.
6. Permissions: simulated as in the risk table.

### Pre-deploy cleanup

One S3 bucket created during the manual labs, before Terraform, still exists in the account. It is outside every Terraform state, so neither the DEV plan nor teardown accounts for it, and its storage keeps accruing. Before deploy day, confirm it holds no evidence you still need, then empty it, including all object versions, and delete it through the console or the lab's original procedure. List it again with the `atlasdesk-` bucket check in the [deployment guide](DEPLOYMENT.md) to confirm it is gone.

### Budget alert

Before bootstrap, create a monthly cost budget of $1 in AWS Budgets with email alerts at 50% and 100% of actual cost and at 100% of forecast. Add a Free Tier usage alert if the account offers one. Budgets without actions are free. The alert does not stop spending, and Billing data lags, so the 24-hour teardown deadline remains the main control.

## Deploy order

1. **Offline checks** in a credential-free shell at the reviewed commit: `scripts/check-repository.sh`, `scripts/terraform-offline.sh` for `bootstrap`, `dev`, `staging` and `prod`, and `checkov --directory terraform --framework terraform --skip-download --compact`. Confirm CI is green for the same commit.
2. **Preflight**: authenticate, confirm the account, and run the read-only discovery commands in the [deployment guide](DEPLOYMENT.md). Choose the AZs, AMI and PostgreSQL minor version to pin in step 5. Decide on the connectivity mode and the trail. Record the teardown deadline.
3. **Bootstrap**: in `terraform/bootstrap`, run `init` and `plan -out`, and review the plan. It should contain only the state bucket and its six controls: public access block, ownership, versioning, encryption, lifecycle and policy. Apply that saved plan. Verify the controls with read-only `s3api` calls. Store an encrypted copy of the local state outside Git.
4. **DEV backend**: download and inspect the Paris RDS CA bundle. Write the private `backend.s3.tfbackend`, confirm bucket ownership with `head-bucket --expected-bucket-owner`, and run `terraform init -lockfile=readonly`.
5. **Deploy-day pinned values**: in the DEV shell, set the three inputs below before the final plan, so the reviewed plan and the apply use the same image, zones and database version. Recheck each value on the day, because the public AMI parameter moves to newer images and RDS can retire minor versions. Use `aws ssm get-parameter` with `aws ec2 describe-images` for the AMI, `describe-instance-type-offerings` for the zones and `describe-orderable-db-instance-options` for the engine, as in the [deployment guide](DEPLOYMENT.md). If a value is no longer valid, choose a current one and record why.

   ```bash
   export TF_VAR_ami_id="$(aws ssm get-parameter \
     --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
     --query Parameter.Value --output text)"
   export TF_VAR_availability_zones='["eu-west-3a","eu-west-3b"]'
   export TF_VAR_db_engine_version=16.16   # planned; confirm it is still offered on db.t4g.micro
   ```

6. **DEV plan**: `terraform plan -out=dev.tfplan`. With default settings, expect **81 to add, 0 to change, 0 to destroy**: 82 with NAT and HTTPS, 73 with the trail disabled. Stop on any change, destroy or unexpected resource.
7. **DEV apply**: record `deploy_start_utc`, then apply the saved plan. RDS takes about 10 to 15 minutes, and the instances start after the database endpoint exists. Then run `terraform output -json controls` and check deletion protection false, Flow Log coverage true, no unattached security groups, and the trail multi-Region with validation.
8. **Acceptance**: run AT-01 to AT-19 in the [acceptance guide](ACCEPTANCE_TESTS.md) and record sanitized results in the [evidence record](../evidence/README.md).
9. **Evidence export**: copy the sanitized evidence, including CloudTrail log files and digests if they are needed.
10. **Teardown** before the deadline: follow the [teardown guide](TEARDOWN.md), verify the inventory is empty and keep the state backend.
11. **Reconciliation**: recheck Billing and credits after 24 to 48 hours. Retire bootstrap only through its separate procedure.

## How the platform works

### Modules

| Module | What it does |
|---|---|
| `bootstrap` (root) | Creates the S3 bucket that stores Terraform state for every environment. It is private, encrypted, versioned and protected from deletion. Its own state stays on the operator's workstation. |
| `platform` | Composes the modules below into one environment. The DEV, STAGING and PROD roots call it with different sizes, CIDRs and protections. |
| `network` | Builds the VPC with six subnets: public, app and data in each of two AZs. Each subnet has its own route table. Public tables route to the Internet Gateway. App tables use the S3 gateway endpoint, plus either private interface endpoints for SSM, SSM Messages and Secrets Manager or one NAT gateway. Data tables have no route out of the VPC. |
| `security-groups` | One group per tier. The Internet can reach only the ALB listener. The ALB can reach the app on 8080, the app can reach PostgreSQL on 5432 and the endpoints on 443, and the app can reach S3 through the regional prefix list. Rules reference groups, not addresses. |
| `storage` | A private bucket holding one synthetic fixture object. It is encrypted, versioned, ACL-free and TLS-only. |
| `database` | A private, encrypted PostgreSQL 16 instance that requires TLS. RDS generates the master credential and keeps it in Secrets Manager, so Terraform never sees the password. Logs export to CloudWatch. |
| `iam` | The EC2 role can read exactly one S3 object, use Session Manager and, in DEV only, read the current database secret. A separate role lets VPC Flow Logs write to one log group. |
| `compute` | Two EC2 instances, one per app subnet, with no public IP, IMDSv2 only and encrypted disks. Cloud-init installs the Python web service and the diagnostic tools from compressed user data. |
| `load-balancer` | A public ALB across both public subnets, forwarding to the two instances and health-checking `/healthz`. HTTPS with redirect is used when an existing certificate is supplied. |
| `monitoring` | VPC Flow Logs to CloudWatch Logs and six alarms covering target health, ALB 5xx, and EC2 and RDS CPU. |
| `audit` | The CloudTrail trail and its log bucket, created only by DEV. |

### Traffic

A request from the Internet reaches the ALB through the Internet Gateway on port 80, or 443 when a certificate is configured. The ALB forwards it over HTTP on port 8080 to one of the two private instances. When an operator runs the database diagnostic, the instance connects to RDS on 5432 with TLS and verifies the server certificate against the Paris RDS CA bundle. Outbound calls from instances to AWS services stay private: S3 goes through the gateway endpoint, and SSM, SSM Messages and Secrets Manager go through interface endpoints. The data subnets have no path to the Internet.

### Identity

Operators run Terraform with their own non-root profile, restricted by account allow-lists in the provider and the backend. Each instance gets temporary credentials from its instance profile through IMDSv2. The web process is blocked from the metadata service, so only root-run diagnostics use those credentials. Operators reach instances only through Session Manager. There is no SSH and no public IP. CloudTrail writes to its bucket under a bucket policy that names the trail, not through an IAM role. GitHub Actions has read-only repository access and no AWS identity.

### Logging

- **CloudTrail**: records who did what to AWS resources, such as API calls, principals, source addresses and errors, in all Regions. Log files go to the trail bucket with hourly integrity digests.
- **VPC Flow Logs**: records accepted and rejected network flows for every interface in the VPC.
- **RDS**: exports PostgreSQL server and upgrade logs.
- **CloudWatch**: collects one-minute EC2 metrics and the built-in ALB and RDS metrics, and evaluates the six alarms.
- **Application logs**: stay in each instance's systemd journal and cloud-init log, so collect them before teardown.

The [SOC playbook](soc/README.md) explains how to combine these sources during an investigation.
