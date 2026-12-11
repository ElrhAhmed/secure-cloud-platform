output "dns_name" {
  description = "Public ALB DNS name. Use the certificate hostname in HTTPS mode."
  value       = aws_lb.public.dns_name
}

output "arn_suffix" {
  description = "ALB dimension used by CloudWatch."
  value       = aws_lb.public.arn_suffix
}

output "target_arn_suffix" {
  description = "Target group dimension used by CloudWatch."
  value       = aws_lb_target_group.app.arn_suffix
}

output "target_group_arn" {
  description = "Target group ARN for live health checks."
  value       = aws_lb_target_group.app.arn
}
