# Operator deployment in Ubuntu Bash

Only the operator should run this live procedure. Use Free Plan, Paris and DEV. Set a teardown deadline under 24 hours. See the [cost and eligibility gate](cost-strategy.md). Keep an authenticated deployment shell separate from offline CI and development. Avoid command tracing and keep saved plans and states on encrypted local storage.

## Preflight

1. Confirm account plan, credit balance and expiry in AWS Billing. Complete the cost checklist for EC2, EBS, ELB, RDS, Secrets Manager, PrivateLink or NAT, public IPv4, SSM, CloudWatch and S3. Check quotas and capacity for both AZs. Confirm no residual manual assets using the inventories in [teardown](TEARDOWN.md).
2. Review branch, working tree, workflow results, every provider lock and the Checkov finding review. Resolve blocking validation or scanner findings before proceeding. Check `terraform version`, `aws --version`, `session-manager-plugin --version`, `jq --version` and `openssl version`. `terraform fmt -check -recursive terraform` and the [offline checks](../terraform/README.md) should run in a credential-free shell.
3. Authenticate through the existing approved non-root profile. Independently check account and principal in the AWS console. In Bash at the repository root, set up the live shell.

```bash
umask 077
repo="$PWD"
export AWS_PROFILE=atlas-dev AWS_REGION=eu-west-3 AWS_DEFAULT_REGION=eu-west-3 AWS_PAGER=""
aws sts get-caller-identity
read -r -p 'Account ID confirmed independently: ' TF_VAR_expected_account_id
export TF_VAR_expected_account_id
if [[ "$(aws sts get-caller-identity --query Account --output text)" != "$TF_VAR_expected_account_id" ]]; then
  printf '%s\n' 'AWS account mismatch. Stop and check the profile.' >&2
  exit 1
fi
```

Stop if account or region differs. Confirm available AZs, instance type options and service support. Inspect existing IAM permissions for the required service roles, IAM pass-role, and S3 state and lock operations. A read-only discovery call succeeding does not establish that write actions are available.

```bash
aws ec2 describe-availability-zones --filters Name=state,Values=available
aws ec2 describe-instance-type-offerings --location-type availability-zone \
  --filters Name=instance-type,Values=t3.micro
aws rds describe-orderable-db-instance-options --engine postgres --db-instance-class db.t4g.micro \
  --query 'OrderableDBInstanceOptions[?starts_with(EngineVersion, `16.`)].[EngineVersion,StorageType]'
aws ec2 describe-vpc-endpoint-services --service-names \
  com.amazonaws.eu-west-3.s3 com.amazonaws.eu-west-3.ssm \
  com.amazonaws.eu-west-3.ssmmessages com.amazonaws.eu-west-3.secretsmanager
aws cloudtrail describe-trails --include-shadow-trails \
  --query 'trailList[].[Name,HomeRegion,IsMultiRegionTrail,IsOrganizationTrail]'
aws iam list-roles --query 'Roles[?starts_with(RoleName, `atlasdesk-`)].RoleName'
aws s3api list-buckets --query 'Buckets[?starts_with(Name, `atlasdesk-`)].Name'
```

If any trail already records management events, set `TF_VAR_enable_audit_trail=false` or reprice, because a second trail is charged. Existing `atlasdesk-` IAM roles or buckets from earlier manual labs will collide with Terraform names: remove them through their original process or stop for review.

For reproducibility, pin the reviewed two availability zones, AMI and available PostgreSQL 16 minor release in private DEV settings. The official public parameter resolves the standard x86_64 AMI. Inspect the AWS-owned image and check it is available and eligible before using it. The optional certificate should already exist in ACM in Paris and cover an existing hostname you control. If omitted, test simple HTTP on the ALB DNS name.

```bash
export TF_VAR_ami_id="$(aws ssm get-parameter \
  --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query Parameter.Value --output text)"
aws ec2 describe-images --owners amazon --image-ids "$TF_VAR_ami_id" \
  --query 'Images[].{Name:Name,State:State,Architecture:Architecture,FreeTierEligible:FreeTierEligible}'
```

Set `TF_VAR_connectivity_mode=nat` only if NAT is approved and selected. Endpoint mode is the default. Record the reason, approved configuration and estimated spend.

## Bootstrap

Check existing bootstrap state first. If already present, retain it and review any proposed changes. If a matching bucket exists without accessible state, stop for ownership and state recovery review.

```bash
cd "$repo/terraform/bootstrap"
terraform init -input=false -lockfile=readonly
terraform plan -input=false -out=bootstrap.tfplan
terraform show bootstrap.tfplan
```

Review expected bucket, account and all six controls. Apply only the saved reviewed plan.

```bash
terraform apply bootstrap.tfplan
export ATLAS_STATE_BUCKET="$(terraform output -raw state_bucket_name)"
aws s3api get-public-access-block --bucket "$ATLAS_STATE_BUCKET"
aws s3api get-bucket-ownership-controls --bucket "$ATLAS_STATE_BUCKET"
aws s3api get-bucket-encryption --bucket "$ATLAS_STATE_BUCKET"
aws s3api get-bucket-versioning --bucket "$ATLAS_STATE_BUCKET"
aws s3api get-bucket-policy --bucket "$ATLAS_STATE_BUCKET" --query Policy --output text | jq
```

Verify Block Public Access, BucketOwnerEnforced, SSE-S3, versioning and TLS deny. Preserve an encrypted private copy of current `terraform.tfstate` and any recovery backup with restrictive permissions. Keep raw plans away from Git. Redact account-specific values from captured evidence.

## DEV

Fetch the public regional certificate bundle directly from the official AWS RDS trust store. A valid bundle is required for hostname-verified PostgreSQL TLS. Review the PEM before setting it as a Terraform variable. [AWS RDS certificate guidance](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/UsingWithRDS.SSL.html)

```bash
cd "$repo/terraform/environments/dev"
curl --fail --silent --show-error --proto '=https' \
  https://truststore.pki.rds.amazonaws.com/eu-west-3/eu-west-3-bundle.pem \
  -o .env.rds-ca
openssl crl2pkcs7 -nocrl -certfile .env.rds-ca | openssl pkcs7 -print_certs -noout
export TF_VAR_rds_ca_bundle="$(cat .env.rds-ca)"
printf 'bucket = "%s"\nallowed_account_ids = ["%s"]\n' \
  "$ATLAS_STATE_BUCKET" "$TF_VAR_expected_account_id" > backend.s3.tfbackend
aws s3api head-bucket --bucket "$ATLAS_STATE_BUCKET" \
  --expected-bucket-owner "$TF_VAR_expected_account_id"
terraform init -input=false -lockfile=readonly -backend-config=backend.s3.tfbackend
terraform workspace show
terraform state list
terraform plan -input=false -lock-timeout=60s -out=dev.tfplan
terraform show dev.tfplan
```

Use workspace `default`. An empty state is expected on first deployment. Stop on unexpected existing resources, replacements, deletions, quota issues or cost uncertainty. Verify single-account and DEV naming, RDS and its managed secret, the selected mode, target counts, security controls and plan cost. Keep no customer or persistent data in the disposable bucket. Do not switch connectivity modes after partial provisioning without reviewing a fresh plan.

```bash
deploy_start_utc="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
terraform apply dev.tfplan
terraform output -json inventory
terraform output -json controls
```

Perform [acceptance tests](ACCEPTANCE_TESTS.md). Use CloudWatch and target health to verify availability. Use SSM to inspect `cloud-init status --long` and both systemd units before running diagnostics. Follow [recovery](runbooks/README.md) for partial apply and [teardown](TEARDOWN.md) before the time limit. Keep private inventory details and configuration available until teardown completes.
