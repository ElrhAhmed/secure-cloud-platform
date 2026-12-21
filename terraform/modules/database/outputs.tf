output "identifier" {
  description = "Database identifier for CloudWatch and operator verification."
  value       = aws_db_instance.postgres.identifier
}

output "hostname" {
  description = "RDS DNS hostname for TLS verification."
  value       = aws_db_instance.postgres.address
}

output "log_group_names" {
  description = "CloudWatch Logs groups receiving the PostgreSQL log exports."
  value       = [for group in aws_cloudwatch_log_group.exports : group.name]
}

output "master_secret_arn" {
  description = "RDS-managed secret ARN. No secret payload is read."
  value       = one(aws_db_instance.postgres.master_user_secret).secret_arn
}

output "deletion_protection" {
  description = "Whether RDS deletion protection is enabled."
  value       = aws_db_instance.postgres.deletion_protection
}

output "multi_az" {
  description = "Whether the RDS instance has a Multi-AZ standby."
  value       = aws_db_instance.postgres.multi_az
}

output "security_group_ids" {
  description = "Security groups attached to the RDS instance."
  value       = aws_db_instance.postgres.vpc_security_group_ids
}
