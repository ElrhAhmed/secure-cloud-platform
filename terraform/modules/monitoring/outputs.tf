output "log_group_name" {
  description = "CloudWatch Logs group receiving VPC Flow Logs."
  value       = aws_cloudwatch_log_group.flow.name
}

output "log_group_arn" {
  description = "Base ARN for the Flow Logs delivery role policy."
  value       = trimsuffix(aws_cloudwatch_log_group.flow.arn, ":*")
}

output "flow_log_id" {
  description = "VPC Flow Log ID for delivery verification."
  value       = aws_flow_log.vpc.id
}

output "flow_log_vpc_id" {
  description = "VPC covered by the Flow Log."
  value       = aws_flow_log.vpc.vpc_id
}

output "flow_log_traffic_type" {
  description = "Traffic captured by the Flow Log."
  value       = aws_flow_log.vpc.traffic_type
}
