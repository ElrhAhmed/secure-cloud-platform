# State backend bootstrap

Status: code authored; local validation, plan, apply and AWS verification pending.

This independent root starts with local state because the remote bucket does not yet exist. Retain an encrypted private backup of bootstrap state outside Git; never delete it casually. Environment roots will later use this bucket with distinct keys and use_lockfile = true (Terraform >=1.10). Locking is not activated by creating a bucket. State access is currently controlled by existing IAM permissions; dedicated per-environment least-privilege roles remain pending.

## First plan (Ubuntu Bash)
Authenticate with the existing non-root authorized profile. Confirm account independently in console. Use the CLI process profile if necessary per AWS documentation.

    export AWS_PROFILE=atlas-dev
    export AWS_REGION=eu-west-3
    read -r -p "Confirmed AWS account ID: " TF_VAR_expected_account_id
    export TF_VAR_expected_account_id
    terraform init
    terraform fmt -check
    terraform validate
    terraform plan -out=bootstrap.tfplan

Expected: six resources to add, zero change/destroy. Review bucket name, account, encryption, ownership, all four public access flags, versioning and TLS deny. Do not apply until cost and plan reviewed. Commit generated .terraform.lock.hcl only, not plan/state/credentials.

## Design and cost
One S3 general-purpose bucket with SSE-S3 (no customer KMS key cost), versioning, ACLs disabled, block public access, deny insecure transport, deletion protection in configuration and no force destroy. No compute, NAT, RDS or DynamoDB. Storage, versions and requests may incur small charges. Bucket name includes account ID; redact it from public evidence. If name conflicts, stop and review. Bootstrap state is local for now; protect it with restrictive permissions and encrypted backup.

After authorized deployment verify public access settings, ownership, encryption, versioning and policy via read-only AWS CLI. Record sanitized proof. Verify locking when first environment backend is initialized. Retain state bucket through workload teardown. Final removal requires explicit reviewed state recovery/retention plan and removal of prevent_destroy; never empty active state.
