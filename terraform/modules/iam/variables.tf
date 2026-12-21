variable "name" {
  description = "Environment-qualified AWS resource name."
  type        = string
  nullable    = false
}

variable "account_id" {
  description = "Operator-confirmed AWS account ID."
  type        = string
  nullable    = false
}

variable "region" {
  description = "AWS Region for service endpoints and regional identifiers."
  type        = string
  nullable    = false
}

variable "sample_arn" {
  description = "Exact object ARN allowed by the runtime role."
  type        = string
  nullable    = false
}

variable "diagnostic_secret_arn" {
  description = "RDS-managed secret the app servers may read, or null for no grant."
  type        = string
}

variable "flow_log_group_arn" {
  description = "CloudWatch Logs group resource for Flow Logs delivery."
  type        = string
  nullable    = false
}
