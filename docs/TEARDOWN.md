# Operator teardown

Capture sanitized acceptance and recovery evidence, record the expected resources before removal, stop test traffic and complete this procedure while the Free Plan remains active. Retain the state backend during workload teardown. Verify the account and region independently and restore the same Terraform variables, profile, repository revision and backend configuration used for DEV.

```bash
cd terraform/environments/dev
aws sts get-caller-identity
if [[ -z "${TF_VAR_expected_account_id:-}" ||
      "$(aws sts get-caller-identity --query Account --output text)" != "$TF_VAR_expected_account_id" ||
      "$(terraform workspace show)" != default ||
      "${AWS_REGION:-}" != eu-west-3 ]]; then
  printf '%s\n' 'Verify the expected account, DEV backend, default workspace and region.' >&2
  exit 1
fi
terraform state list
terraform output -json inventory > .env.dev-inventory
terraform plan -destroy -input=false -lock-timeout=60s -out=dev-destroy.tfplan
terraform show dev-destroy.tfplan
```

The reviewed plan must cover only DEV-owned resources, including the CloudTrail trail and its bucket. Export any CloudTrail log files and digests needed as evidence before applying, because DEV teardown deletes them. Confirm the disposable bucket contains only demonstration data and verify that backup retention and RDS final snapshot behavior are as intended. If state is missing, follow [state recovery](runbooks/README.md). Under an exclusive operator change window, apply the reviewed destroy plan.

```bash
terraform apply dev-destroy.tfplan
terraform state list
```

An empty state is expected. CloudTrail can deliver one last log file shortly after the trail is deleted. If bucket deletion fails with `BucketNotEmpty`, create and review a fresh destroy plan and apply it. Capture before/after values privately and redact them for evidence. Cross-check the original inventory and resources below, including any optional resources created outside the workload state during acceptance. Interpret terminated/deleting states according to service status and recheck once deletion completes.

```bash
aws ec2 describe-instances --filters Name=tag:Project,Values=AtlasDesk Name=tag:Environment,Values=dev
aws ec2 describe-volumes --filters Name=tag:Project,Values=AtlasDesk
aws ec2 describe-snapshots --owner-ids self --filters Name=tag:Project,Values=AtlasDesk
aws ec2 describe-nat-gateways --filter Name=tag:Name,Values=atlasdesk-dev
aws ec2 describe-addresses --filters Name=tag:Name,Values=atlasdesk-dev-nat
aws ec2 describe-vpc-endpoints --filters Name=vpc-id,Values="$(jq -r .vpc_id .env.dev-inventory)"
aws elbv2 describe-load-balancers --query 'LoadBalancers[?LoadBalancerName==`atlasdesk-dev`]'
aws elbv2 describe-target-groups --query 'TargetGroups[?TargetGroupName==`atlasdesk-dev`]'
aws rds describe-db-instances --query 'DBInstances[?DBInstanceIdentifier==`atlasdesk-dev`]'
aws rds describe-db-snapshots --db-instance-identifier atlasdesk-dev
aws rds describe-db-instance-automated-backups --db-instance-identifier atlasdesk-dev
aws secretsmanager list-secrets --include-planned-deletion --query 'SecretList[?OwningService==`rds`].[Name,DeletedDate]'
aws s3api list-buckets --query 'Buckets[?starts_with(Name, `atlasdesk-dev-assets-`)].Name'
aws logs describe-log-groups --log-group-name-prefix /atlasdesk/dev/
aws logs describe-log-groups --log-group-name-prefix /aws/rds/instance/atlasdesk-dev/
aws cloudtrail describe-trails --trail-name-list atlasdesk-dev
aws s3api list-buckets --query 'Buckets[?starts_with(Name, `atlasdesk-dev-trail-`)].Name'
aws cloudwatch describe-alarms --alarm-name-prefix atlasdesk-dev-
```

Use the original ID list and console where volumes, snapshots, managed secrets and auto-assigned IPv4 may lack project tags. Check for leftover VPCs, ENIs, RDS restore instances and snapshots, flow logs, S3 data and bucket versions. An AccessDenied response does not establish absence. Compare Billing and credits after reporting delay and record the check date. See [failure recovery](runbooks/README.md) for failed deletion.

## Final bootstrap retirement

Keep the bucket while any environment, test resource or recovery dependency remains. Obtain explicit operator approval for retirement, pause concurrent writers and take encrypted copies of bootstrap state and all required state object versions. Verify ownership, state lineage and the encrypted copies. Enumerate all object versions and delete markers privately.

```bash
aws s3api list-object-versions --bucket "$ATLAS_STATE_BUCKET"
```

Once the operator proves that every workload is gone and the backend is no longer required, review intentional deletion of each version, old lock version and delete marker, for example via the S3 console with **Show versions** enabled. Keep `force_destroy = false`. In a reviewed local change remove the bootstrap bucket's `prevent_destroy` lifecycle setting, create a bootstrap destroy plan and verify that it contains only the known state bucket and its controls. Apply that saved plan as the operator. Verify the bucket is gone, retain the encrypted archive according to policy, and recheck Billing after the reporting delay.
