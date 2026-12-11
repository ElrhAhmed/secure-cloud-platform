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

variable "instance_ids" {
  description = "Application EC2 instance IDs keyed by Availability Zone slot."
  type        = map(string)
  nullable    = false
}

variable "app_port" {
  description = "TCP port used by the HTTP process and ALB targets."
  type        = number
  nullable    = false
}

variable "certificate_arn" {
  description = "Existing matching ACM certificate, or null for demonstration HTTP."
  type        = string
}

variable "deletion_protection" {
  description = "Whether AWS prevents deletion until explicitly disabled."
  type        = bool
  nullable    = false
}
