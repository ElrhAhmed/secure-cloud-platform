output "instance_ids" {
  description = "EC2 instance IDs keyed by availability-zone slot."
  value       = { for key, instance in aws_instance.app : key => instance.id }
}
