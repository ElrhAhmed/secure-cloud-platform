variable "name" {
  description = "Environment-qualified AWS resource name."
  type        = string
  nullable    = false
}

variable "subnet_ids" {
  description = "Subnets hosting this component."
  type        = list(string)
  nullable    = false
}

variable "security_group_id" {
  description = "Security group attached to this component."
  type        = string
  nullable    = false
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  nullable    = false
}

variable "engine_version" {
  description = "PostgreSQL 16 engine version or major series."
  type        = string
  nullable    = false
}

variable "multi_az" {
  description = "Whether RDS provisions a standby in another Availability Zone."
  type        = bool
  nullable    = false
}

variable "backup_retention_days" {
  description = "RDS automated backup retention in days."
  type        = number
  nullable    = false
}

variable "deletion_protection" {
  description = "Whether AWS prevents deletion until explicitly disabled."
  type        = bool
  nullable    = false
}

variable "disposable" {
  description = "Whether DEV data may be purged during teardown."
  type        = bool
  nullable    = false
}

variable "log_retention_days" {
  description = "CloudWatch retention for the exported PostgreSQL and upgrade logs."
  type        = number
  nullable    = false
}
