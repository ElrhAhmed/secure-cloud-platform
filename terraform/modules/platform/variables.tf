variable "environment" {
  description = "Environment name used for resource naming and lifecycle."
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

variable "vpc_cidr" {
  description = "IPv4 /16 parent range for the six tier subnets."
  type        = string
  nullable    = false
}

variable "availability_zones" {
  description = "Ordered pair of AZ names. Null selects the first two available AZs."
  type        = list(string)
}

variable "connectivity_mode" {
  description = "Private service connectivity mode, endpoints or nat."
  type        = string
  nullable    = false
}

variable "instance_type" {
  description = "x86_64 burstable EC2 instance type."
  type        = string
  nullable    = false
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  nullable    = false
}

variable "db_engine_version" {
  description = "RDS PostgreSQL 16 version."
  type        = string
  nullable    = false
}

variable "db_multi_az" {
  description = "Whether the RDS instance uses a standby in another AZ."
  type        = bool
  nullable    = false
}

variable "backup_retention_days" {
  description = "RDS automated backup retention in days."
  type        = number
  nullable    = false
}

variable "log_retention_days" {
  description = "CloudWatch retention for the VPC Flow Log group."
  type        = number
  nullable    = false
}

variable "ami_id" {
  description = "Reviewed Amazon Linux 2023 AMI ID, or null for the AWS public parameter."
  type        = string
}

variable "certificate_arn" {
  description = "Existing matching ACM certificate, or null for demonstration HTTP."
  type        = string
}

variable "rds_ca_bundle" {
  description = "Public AWS RDS regional CA bundle in PEM format."
  type        = string
  nullable    = false
}

variable "deletion_protection" {
  description = "AWS deletion protection for RDS and the ALB. Only disposable DEV may disable it."
  type        = bool
  nullable    = false

  validation {
    condition     = var.deletion_protection || var.environment == "dev"
    error_message = "Persistent environments must enable deletion protection."
  }
}

variable "enable_audit_trail" {
  description = "Create the account's management-events CloudTrail trail. Enable in one root per account."
  type        = bool
  nullable    = false
}
