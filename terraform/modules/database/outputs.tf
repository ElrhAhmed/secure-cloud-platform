output "identifier" {
  description = "Database identifier for CloudWatch and operator verification."
  value       = aws_db_instance.postgres.identifier
}

output "hostname" {
  description = "RDS DNS hostname for TLS verification."
  value       = aws_db_instance.postgres.address
}

output "master_secret_arn" {
  description = "RDS-managed secret ARN. No secret payload is read."
  value       = one(aws_db_instance.postgres.master_user_secret).secret_arn
}
