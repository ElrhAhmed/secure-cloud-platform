variable "name" {
  description = "Environment-qualified AWS resource name."
  type        = string
  nullable    = false
}

variable "vpc_id" {
  description = "VPC hosting the platform."
  type        = string
  nullable    = false
}

variable "app_port" {
  description = "TCP port used by the HTTP process and ALB targets."
  type        = number
  nullable    = false
}

variable "connectivity_mode" {
  description = "Private service connectivity mode, endpoints or nat."
  type        = string
  nullable    = false
}

variable "s3_prefix_list_id" {
  description = "AWS-managed regional S3 prefix list ID."
  type        = string
  nullable    = false
}

variable "enable_https" {
  description = "Whether the public ALB accepts HTTPS in addition to HTTP."
  type        = bool
  nullable    = false
}
