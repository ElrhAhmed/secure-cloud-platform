output "state_bucket_name" {
  description = "Bucket for the platform state backend."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_region" {
  description = "Region of the state bucket."
  value       = var.aws_region
}
