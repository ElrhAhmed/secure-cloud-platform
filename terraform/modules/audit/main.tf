data "aws_partition" "current" {}

locals {
  partition   = data.aws_partition.current.partition
  bucket_name = "${var.name}-trail-${var.account_id}-${var.region}"
  bucket_arn  = "arn:${local.partition}:s3:::${local.bucket_name}"
  # Built from known inputs so the bucket policy can be written before the trail exists.
  trail_arn = "arn:${local.partition}:cloudtrail:${var.region}:${var.account_id}:trail/${var.name}"
}

resource "aws_s3_bucket" "trail" {
  # checkov:skip=CKV_AWS_145:SSE-S3 (AES256) is used; a KMS CMK adds cost outside the project budget.
  # checkov:skip=CKV_AWS_144:Cross-region replication doubles storage for a single-Region trail.
  # checkov:skip=CKV_AWS_18:Server access logging of the audit bucket would need a further log bucket.
  # checkov:skip=CKV2_AWS_62:No consumer for S3 event notifications on the audit bucket.
  bucket        = local.bucket_name
  force_destroy = var.force_destroy
  tags          = { Name = local.bucket_name }

  lifecycle {
    precondition {
      condition     = length(local.bucket_name) <= 63
      error_message = "The CloudTrail bucket name exceeds the 63-character S3 limit."
    }
  }
}

resource "aws_s3_bucket_public_access_block" "trail" {
  bucket                  = aws_s3_bucket.trail.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "trail" {
  bucket = aws_s3_bucket.trail.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "trail" {
  bucket = aws_s3_bucket.trail.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "trail" {
  bucket = aws_s3_bucket.trail.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "trail" {
  bucket = aws_s3_bucket.trail.id

  rule {
    id     = "expire-audit-logs"
    status = "Enabled"
    filter {}

    expiration {
      days = var.log_retention_days
    }

    noncurrent_version_expiration {
      noncurrent_days = 7
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.trail]
}

resource "aws_s3_bucket_policy" "trail" {
  bucket = aws_s3_bucket.trail.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [local.bucket_arn, "${local.bucket_arn}/*"]
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      },
      {
        Sid       = "AWSCloudTrailAclCheck"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:GetBucketAcl"
        Resource  = local.bucket_arn
        Condition = { StringEquals = { "aws:SourceArn" = local.trail_arn } }
      },
      {
        Sid       = "AWSCloudTrailWrite"
        Effect    = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = "${local.bucket_arn}/AWSLogs/${var.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"  = "bucket-owner-full-control"
            "aws:SourceArn" = local.trail_arn
          }
        }
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.trail]
}

resource "aws_cloudtrail" "management" {
  # checkov:skip=CKV_AWS_35:Log files use SSE-S3 on the dedicated bucket; a KMS CMK adds cost outside the project budget.
  # checkov:skip=CKV_AWS_252:No SNS consumer for delivery notifications; delivery is checked during acceptance.
  # checkov:skip=CKV2_AWS_10:CloudWatch Logs delivery is a second, paid copy of the events.
  name                          = var.name
  s3_bucket_name                = aws_s3_bucket.trail.bucket
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  enable_logging                = true

  # Management events only. Data events and Insights are paid and are not selected.
  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  tags = { Name = var.name }

  # CloudTrail validates the bucket policy when the trail is created.
  depends_on = [
    aws_s3_bucket_policy.trail,
    aws_s3_bucket_ownership_controls.trail,
    aws_s3_bucket_server_side_encryption_configuration.trail,
  ]
}
