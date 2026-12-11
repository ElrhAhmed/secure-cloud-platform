variable "name" {
  description = "Environment-qualified AWS resource name."
  type        = string
  nullable    = false
}

variable "environment" {
  description = "Environment name used for resource naming and lifecycle."
  type        = string
  nullable    = false
}

variable "retention_days" {
  description = "VPC Flow Logs retention in days."
  type        = number
  nullable    = false
}

variable "vpc_id" {
  description = "VPC hosting the platform."
  type        = string
  nullable    = false
}

variable "flow_role_arn" {
  description = "IAM role assumed by VPC Flow Logs for delivery."
  type        = string
  nullable    = false
}

variable "alb_arn_suffix" {
  description = "ALB namespace dimension identifier."
  type        = string
  nullable    = false
}

variable "target_arn_suffix" {
  description = "ALB target group namespace dimension identifier."
  type        = string
  nullable    = false
}

variable "db_identifier" {
  description = "RDS instance name for CloudWatch metrics."
  type        = string
  nullable    = false
}

variable "instance_ids" {
  description = "Application EC2 instance IDs keyed by Availability Zone slot."
  type        = map(string)
  nullable    = false
}
