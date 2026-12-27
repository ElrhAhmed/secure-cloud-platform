resource "aws_s3_bucket" "app" {
  # checkov:skip=CKV_AWS_145:SSE-S3 (AES256) is used; a KMS CMK adds cost outside the project budget.
  # checkov:skip=CKV_AWS_144:Cross-region replication doubles storage and transfer for a single sample object.
  # checkov:skip=CKV_AWS_18:Server access logging needs a further log bucket; CloudTrail and the controlled S3 tests cover the bucket.
  # checkov:skip=CKV2_AWS_62:No consumer for S3 event notifications in this workload.
  bucket        = var.bucket_name
  force_destroy = var.force_destroy
  tags          = { Name = var.bucket_name }
}

resource "aws_s3_bucket_public_access_block" "app" {
  bucket                  = aws_s3_bucket.app.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "app" {
  bucket = aws_s3_bucket.app.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = aws_s3_bucket.app.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "app" {
  bucket = aws_s3_bucket.app.id

  rule {
    id     = "expire-old-versions-and-uploads"
    status = "Enabled"
    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.app]
}

resource "aws_s3_bucket_policy" "app" {
  bucket = aws_s3_bucket.app.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.app.arn, "${aws_s3_bucket.app.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.app]
}

resource "aws_s3_object" "sample" {
  bucket                 = aws_s3_bucket.app.id
  key                    = "samples/welcome.txt"
  content                = "AtlasDesk application file. No customer data.\n"
  content_type           = "text/plain"
  server_side_encryption = "AES256"

  depends_on = [aws_s3_bucket_ownership_controls.app, aws_s3_bucket_versioning.app, aws_s3_bucket_policy.app]
}
