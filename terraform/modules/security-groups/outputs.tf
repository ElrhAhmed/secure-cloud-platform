output "ids" {
  description = "Security group IDs by tier."
  value       = { for tier, group in aws_security_group.tier : tier => group.id }
}

output "endpoint_ids" {
  description = "Security group for interface endpoints, when enabled."
  value       = var.connectivity_mode == "endpoints" ? [aws_security_group.tier["endpoint"].id] : []
}
