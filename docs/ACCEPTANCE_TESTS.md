# DEV live acceptance tests

These are operator procedures and expected results. Record actual outcomes in the [evidence index](../evidence/README.md). Run after the reviewed [DEV deployment](DEPLOYMENT.md), in that live DEV shell, with the same account, backend and Terraform inputs. Tests use only the operator's isolated DEV resources.

```bash
cd "$repo/terraform/environments/dev"
aws sts get-caller-identity
terraform output -json inventory > .env.dev-inventory
vpc="$(jq -r .vpc_id .env.dev-inventory)"
db="$(jq -r .db_identifier .env.dev-inventory)"
dbhost="$(jq -r .db_hostname .env.dev-inventory)"
alb="$(jq -r .alb_dns .env.dev-inventory)"
bucket="$(jq -r .app_bucket .env.dev-inventory)"
key="$(jq -r .sample_key .env.dev-inventory)"
i_a="$(jq -r .instances.app_a .env.dev-inventory)"
i_b="$(jq -r .instances.app_b .env.dev-inventory)"
targets="$(jq -r .target_group_arn .env.dev-inventory)"
flow_group="$(jq -r .flow_log_group .env.dev-inventory)"
flow_id="$(jq -r .flow_log_id .env.dev-inventory)"
trail="$(jq -r .audit_trail .env.dev-inventory)"
trail_bucket="$(jq -r .audit_bucket .env.dev-inventory)"
url="http://$alb"
```

For the HTTPS profile set `url` to the existing certificate hostname over HTTPS after verifying DNS. Capture UTC date, test ID, expected and actual result, scope, relevant tags and cleanup status. Publish only redacted evidence. Keep raw outputs private. Unless otherwise specified, commands below are read-only and require no resource cleanup.

| ID and requirement | Preconditions and commands | Expected, failure interpretation and evidence |
|---|---|---|
| AT-01 Deployment | Saved plan reviewed and applied. Run `terraform state list` and inspect the inventory above. | All reviewed components appear in DEV. Missing resources indicate partial apply or wrong state. Record counts and apply summary. |
| AT-02 Idempotency | Healthy completed apply and same variables. Run `terraform plan -detailed-exitcode -lock-timeout=60s` then `echo $?`. | 0 means no changes, 2 means drift or changed inputs, 1 means an error. Capture result and any redacted diff. |
| AT-03 Remote state | DEV input and bucket confirmed. Run `aws s3api head-object --bucket "$ATLAS_STATE_BUCKET" --key dev/terraform.tfstate` and `aws s3api get-bucket-versioning --bucket "$ATLAS_STATE_BUCKET"`. | State object exists, reports encryption and has versioning enabled. Missing or denied can mean backend or IAM mismatch. Record metadata only. |
| AT-04 Lock contention | Open two DEV operator terminals with the same approved environment variables. In A run `terraform console`. In B run `terraform plan -refresh=false -lock-timeout=5s`. | B reports failure acquiring the lock. If it proceeds, inspect backend mode, key, account and workspace. Record redacted error. Exit A and verify B can now plan. |
| AT-05 ALB and health | DNS resolves and targets warm. Run `curl --fail --max-time 10 "$url/"` and `curl --fail --max-time 10 "$url/healthz"`. | HTTP 200 returns sample identity and `{"status":"ok"}`. Failures distinguish DNS, listener, target health and application service. Capture status/body. |
| AT-06 Target diversity | Run `aws elbv2 describe-target-health --target-group-arn "$targets"`. Compare with `aws ec2 describe-instances --instance-ids "$i_a" "$i_b" --query 'Reservations[].Instances[].[InstanceId,Placement.AvailabilityZone]'`. | Exactly two healthy instances in distinct AZs. Inspect target reason and host journal if not. Capture redacted target/AZ states. |
| AT-07 Private EC2 | Run `aws ec2 describe-instances --instance-ids "$i_a" "$i_b" --query 'Reservations[].Instances[].[PublicIpAddress,SubnetId,MetadataOptions.HttpTokens,NetworkInterfaces[0].Groups]'`. Inspect `aws ec2 describe-route-tables --filters Name=vpc-id,Values="$vpc"`. | Public IPv4 is null, IMDS tokens required and app routes match the selected profile. Public IPv4 or wrong route/SG is a deployment defect. Record subnets and privacy fields. |
| AT-08 RDS TLS and runtime secret | From each approved SSM shell, check the tooling unit and run `sudo /opt/atlasdesk/diagnose.py database`. | `managed_secret` and `database` report pass. Failure before secret pass suggests IAM/endpoint/agent issues. After secret pass, investigate DB readiness, SG, CA or DNS. Capture status only. |
| AT-09 Unauthorized DB path | From the operator workstation outside the VPC, run `timeout 6 bash -c 'exec 3<>"/dev/tcp/$1/5432"' _ "$dbhost"` and inspect DB SG using the command below. Optional approved Reachability Analyzer check described below. | No external connection and precisely one App-SG PostgreSQL source in AWS configuration. A timeout alone establishes only the observed external path failure. Evidence includes SG references and optional model result. |
| AT-10 Authorized S3 | In both SSM shells, run `sudo /opt/atlasdesk/diagnose.py s3`. | Both report pass using their EC2 roles. Check app role, endpoint policy, route and fixture if either fails. Capture status only. |
| AT-11 Explicit negative S3 test | In both SSM shells, run `sudo /opt/atlasdesk/diagnose.py s3-deny`. Inspect the Terraform IAM role policy or simulate `s3:DeleteObject` for the fixture using IAM Policy Simulator, if permitted. | List request returns AccessDenied. A timeout fails the test. Simulation should yield implicit deny for delete. Capture status or simulation, then close sessions. Do not delete an object as an access test. |
| AT-12 Anonymous S3 denied | Run `aws s3api head-object --bucket "$bucket" --key "$key" --no-sign-request` from the operator shell after AT-10 passes. | 403 with no data. 200 is public exposure and requires containment. Capture status without raw resource identifiers. |
| AT-13 At-rest encryption | Run the encryption commands below. | EBS volumes encrypted, RDS StorageEncrypted true, and the state, fixture and trail buckets use AES256. Unexpected settings require reconciliation with state before reuse. Record encryption flags. |
| AT-14 Metrics and alarms | Generate a few requests to the ALB. Run `aws cloudwatch describe-alarms --alarm-name-prefix atlasdesk-dev-`. Inspect metrics for EC2 CPU, ALB healthy targets/5xx and RDS CPU/connections in the AWS console. | Correct dimensions and alarm settings. Metrics may take several minutes and sparse 5xx is expected. Capture one active metric view and alarm list. |
| AT-15 Flow Logs and SG behavior | Verify delivery and generate one rejected attempt between the two DEV app nodes as described below. | Flow Logs delivery active, unrelated TCP denied and matching time/ENI/port reject eventually appears. Missing records may indicate aggregation, no traffic or delivery issues. Evidence includes timestamp, port and action. |
| AT-16 Backup and recovery | Run `aws rds describe-db-instances --db-instance-identifier "$db" --query 'DBInstances[0].[BackupRetentionPeriod,LatestRestorableTime]'`. Follow [runbook](runbooks/README.md) for a separately approved restore proof. | Backup retention is 1 and a restorable timestamp appears after the first backup. Actual recovery requires a recorded restore test with temporary-resource cleanup. |
| AT-17 Incident triage | Repeat AT-11 or AT-15 with a UTC start time. Use the [SOC playbook](soc/README.md) and [incident template](incidents/README.md). | Document all investigation stages and distinguish observed facts from hypotheses. Close SSM sessions and restore systems changed for availability tests. |
| AT-19 Management audit trail | Run `aws cloudtrail get-trail-status --name "$trail"` and `aws cloudtrail get-event-selectors --trail-name "$trail"`. After at least one hour, run `aws cloudtrail validate-logs --trail-arn "$(aws cloudtrail describe-trails --trail-name-list "$trail" --query 'trailList[0].TrailARN' --output text)" --start-time "$deploy_start_utc"`. Run `aws s3api get-public-access-block --bucket "$trail_bucket"`. Find the operator's `CreateSecurityGroup` call with `aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=CreateSecurityGroup --max-results 5`. | `IsLogging` true with a recent `LatestDeliveryTime` and no delivery error, management events only, all digest and log files valid, all four public access blocks true and the operator principal shown on the event. Failures point to the bucket policy, an existing trail or delivery delay. Capture redacted status and event fields. |
| AT-18 Complete teardown | Execute [teardown](TEARDOWN.md) while retaining state backend. | Workload state empty and original inventory verified absent or terminated, including optional test assets. Residual cost check follows Billing refresh. Capture before/after summary and anomalies. |

## Supporting commands

Connect to each instance separately with `aws ssm start-session --target "$i_a"` and then with `"$i_b"` replacing `"$i_a"`. Inside the session use `sudo cloud-init status --long` and `sudo systemctl status atlasdesk.service atlasdesk-tools.service --no-pager`. Exit when done.

For AT-09 and AT-13, run in the operator shell.

```bash
db_sg="$(aws rds describe-db-instances --db-instance-identifier "$db" \
  --query 'DBInstances[0].VpcSecurityGroups[0].VpcSecurityGroupId' --output text)"
aws ec2 describe-security-group-rules --filters Name=group-id,Values="$db_sg"
aws rds describe-db-instances --db-instance-identifier "$db" \
  --query 'DBInstances[0].{Private:PubliclyAccessible,Encrypted:StorageEncrypted}'
aws ec2 describe-volumes --filters "Name=attachment.instance-id,Values=$i_a,$i_b" \
  --query 'Volumes[].[Encrypted,VolumeType,Size]'
aws s3api get-bucket-encryption --bucket "$bucket"
aws s3api get-bucket-encryption --bucket "$ATLAS_STATE_BUCKET"
aws s3api get-bucket-encryption --bucket "$trail_bucket"
```

For a model-based AT-09 test within DEV, use the AWS Reachability Analyzer console only after verifying eligibility and cost. Analyze TCP 5432 from a DEV ALB ENI to the private RDS ENI. Expect an unreachable path and inspect the SG evaluation. The ALB cannot originate arbitrary PostgreSQL test traffic, so this procedure checks the configured network model. Delete the analysis and path afterward. Record this optional check separately from the external connection attempt.

For AT-15, confirm the Flow Log, then obtain a peer application private address for the controlled connection attempt.

```bash
aws ec2 describe-flow-logs --flow-log-ids "$flow_id"
aws ec2 describe-instances --instance-ids "$i_b" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text
```

In the SSM session to `app_a`, substitute the confirmed DEV peer private IPv4 for `PEER_APP_PRIVATE_IPV4` and run one connection attempt.

```bash
peer=PEER_APP_PRIVATE_IPV4
date -u
timeout 5 bash -c 'exec 3<>"/dev/tcp/$1/22"' _ "$peer"
```

Wait for the configured aggregation window and delivery delay. In the operator shell run `aws logs filter-log-events --log-group-name "$flow_group" --filter-pattern "REJECT" --limit 50`. Match the test time, source ENI, peer address and destination port. A record confirms rejection and does not identify the requesting person or establish which policy rule caused it.

## Screenshot checklist

| Evidence | Screenshot must show |
|---|---|
| Deployment and state | Applied counts, state key metadata or lock contention error with account, bucket suffix and lock ID redacted |
| Edge and workloads | Sample HTTP health response, two healthy targets in separate AZs and blank EC2 public IPv4 fields |
| Database | RDS private and encrypted flags, PostgreSQL SG source reference and diagnostic status without credentials |
| S3 | Public access block settings, successful signed fixture check, denied unsigned check and denied list status |
| Telemetry | Alarm dimensions and timestamps plus sanitized Flow Logs record linked to the test |
| Recovery | Backup timestamp or approved restore verification and completion time |
| Cleanup and cost | Empty DEV state, absence or termination of prior resources and timestamped aggregate billing/credit result |
