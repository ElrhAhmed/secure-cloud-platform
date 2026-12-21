output "inventory" {
  description = "Deployment inventory for acceptance and teardown. Treat identifiers as private."
  value       = module.platform.inventory
}

output "controls" {
  description = "Non-secret security settings for review and tests."
  value       = module.platform.controls
}
