mock_provider "aws" {}

variables {
  expected_account_id = "000000000000"
}

run "protected_state" {
  command = plan

  assert {
    condition = (
      aws_s3_bucket.state.force_destroy == false &&
      aws_s3_bucket_public_access_block.state.block_public_acls &&
      aws_s3_bucket_public_access_block.state.block_public_policy &&
      aws_s3_bucket_public_access_block.state.ignore_public_acls &&
      aws_s3_bucket_public_access_block.state.restrict_public_buckets &&
      one(aws_s3_bucket_versioning.state.versioning_configuration).status == "Enabled" &&
      one(aws_s3_bucket_ownership_controls.state.rule).object_ownership == "BucketOwnerEnforced"
    )
    error_message = "The state bucket must retain versions and block public access and ACLs."
  }

  assert {
    condition = (
      one(one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256" &&
      one(aws_s3_bucket_lifecycle_configuration.state.rule).status == "Enabled" &&
      one(one(aws_s3_bucket_lifecycle_configuration.state.rule).noncurrent_version_expiration).noncurrent_days >= 90 &&
      one(one(aws_s3_bucket_lifecycle_configuration.state.rule).noncurrent_version_expiration).newer_noncurrent_versions >= 10 &&
      length(one(aws_s3_bucket_lifecycle_configuration.state.rule).transition) == 0 &&
      one(one(aws_s3_bucket_lifecycle_configuration.state.rule).expiration).expired_object_delete_marker
    )
    error_message = "State lifecycle may only expire old noncurrent versions. Current state must never expire."
  }
}
