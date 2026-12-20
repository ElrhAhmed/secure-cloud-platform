output "trail_arn" {
  description = "ARN of the management-events trail."
  value       = aws_cloudtrail.management.arn
}

output "trail_name" {
  description = "Name of the management-events trail."
  value       = aws_cloudtrail.management.name
}

output "bucket" {
  description = "Private bucket receiving CloudTrail log files."
  value       = aws_s3_bucket.trail.bucket
}

output "multi_region" {
  description = "Whether the trail records events from all Regions."
  value       = aws_cloudtrail.management.is_multi_region_trail
}

output "log_file_validation" {
  description = "Whether CloudTrail writes digest files for integrity validation."
  value       = aws_cloudtrail.management.enable_log_file_validation
}
