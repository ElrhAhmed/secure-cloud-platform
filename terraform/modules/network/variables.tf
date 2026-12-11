variable "name" {
  description = "Environment-qualified AWS resource name."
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

  validation {
    condition     = endswith(var.vpc_cidr, "/16") && can(cidrnetmask(var.vpc_cidr))
    error_message = "Provide an IPv4 /16 VPC CIDR."
  }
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

variable "endpoint_security_group_ids" {
  description = "Security groups attached to PrivateLink endpoint ENIs."
  type        = list(string)
  nullable    = false
}

variable "sample_object_arn" {
  description = "Exact ARN of the demonstration object accessible through the S3 endpoint."
  type        = string
  nullable    = false
}

variable "app_bucket_arn" {
  description = "Bucket ARN for the controlled list-authorization check."
  type        = string
  nullable    = false
}

variable "enable_secret_endpoint" {
  description = "Also provision the Secrets Manager interface endpoint for DEV diagnostics."
  type        = bool
  nullable    = false
}
