variable "name" {
  description = "Environment-qualified AWS resource name."
  type        = string
  nullable    = false
}

variable "subnet_ids" {
  description = "Subnets hosting this component."
  type        = map(string)
  nullable    = false
}

variable "security_group_id" {
  description = "Security group attached to this component."
  type        = string
  nullable    = false
}

variable "instance_profile" {
  description = "IAM instance profile for EC2."
  type        = string
  nullable    = false
}

variable "instance_type" {
  description = "x86_64 burstable EC2 instance type."
  type        = string
  nullable    = false
}

variable "ami_id" {
  description = "Resolved or operator-pinned official Amazon Linux 2023 AMI ID."
  type        = string
  nullable    = false
}

variable "app_port" {
  description = "TCP port used by the HTTP process and ALB targets."
  type        = number
  nullable    = false
}

variable "rds_ca_bundle" {
  description = "Public AWS RDS regional CA bundle in PEM format."
  type        = string
  nullable    = false
}

variable "app_config" {
  description = "Non-secret settings for host-side S3 and database diagnostics."
  type        = object({ region = string, bucket = string, key = string, db_hostname = string, diagnostic_secret_arn = string })
  nullable    = false
}

variable "environment" {
  description = "Environment tag for the EC2 root EBS volumes."
  type        = string
  nullable    = false
}
