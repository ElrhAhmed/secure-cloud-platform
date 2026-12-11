output "inventory" {
  description = "Deployment inventory for acceptance and teardown. Treat identifiers as private."
  value       = module.platform.inventory
}
