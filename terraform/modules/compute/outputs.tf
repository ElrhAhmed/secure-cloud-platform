output "instance_ids" {
  description = "EC2 instance IDs keyed by availability-zone slot."
  value       = { for key, instance in aws_instance.app : key => instance.id }
}

output "security_group_ids" {
  description = "Security groups attached to the application instances."
  value       = distinct(flatten([for instance in aws_instance.app : tolist(instance.vpc_security_group_ids)]))
}
