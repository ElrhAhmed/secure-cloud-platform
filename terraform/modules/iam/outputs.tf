output "instance_profile" {
  description = "Instance profile with its required runtime and management policies attached."
  value       = aws_iam_instance_profile.workload.name
  depends_on  = [aws_iam_role_policy.workload, aws_iam_role_policy_attachment.session_manager]
}

output "flow_role_arn" {
  description = "VPC Flow Logs delivery role with its policy attached."
  value       = aws_iam_role.flow.arn
  depends_on  = [aws_iam_role_policy.flow]
}
