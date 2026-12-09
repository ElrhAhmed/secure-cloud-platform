output "state_bucket_name" {
  description = "Bucket for environment state backends."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_region" {
  description = "Region for environment state backends."
  value       = var.aws_region
}
