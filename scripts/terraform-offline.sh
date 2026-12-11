#!/usr/bin/env bash
set -euo pipefail

root="${1:?Pass bootstrap, dev, staging or prod}"
case "$root" in
  bootstrap) directory=terraform/bootstrap ;;
  dev|staging|prod) directory="terraform/environments/$root" ;;
  *) exit 2 ;;
esac

unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
unset AWS_WEB_IDENTITY_TOKEN_FILE AWS_ROLE_ARN AWS_CONTAINER_CREDENTIALS_RELATIVE_URI
unset AWS_CONTAINER_CREDENTIALS_FULL_URI AWS_CONTAINER_AUTHORIZATION_TOKEN AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE
unset AWS_SECURITY_TOKEN AWS_CREDENTIAL_FILE AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE
unset TF_CLI_ARGS TF_CLI_ARGS_init TF_CLI_ARGS_validate TF_CLI_ARGS_test TF_DATA_DIR TF_WORKSPACE
export AWS_CONFIG_FILE=/dev/null AWS_SHARED_CREDENTIALS_FILE=/dev/null
export AWS_EC2_METADATA_DISABLED=true TF_IN_AUTOMATION=true CHECKPOINT_DISABLE=1

# Keep offline dependency metadata separate from the operator's initialized backend.
export TF_DATA_DIR="$PWD/.validation/terraform/$root"
mkdir -p "$TF_DATA_DIR"

terraform -chdir="$directory" init -backend=false -input=false -lockfile=readonly -no-color
terraform -chdir="$directory" validate -no-color
terraform -chdir="$directory" test -no-color
