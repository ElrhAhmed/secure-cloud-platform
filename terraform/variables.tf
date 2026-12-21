variable "expected_account_id" {
  description = "AWS account ID the provider is allowed to use."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Supply a 12-digit AWS account ID."
  }
}

variable "region" {
  description = "AWS Region for every resource."
  type        = string
  default     = "eu-west-3"
  nullable    = false
}

variable "name" {
  description = "Prefix for resource names."
  type        = string
  default     = "atlasdesk"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,15}$", var.name))
    error_message = "Use 3 to 16 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "vpc_cidr" {
  description = "IPv4 /16 range for the VPC. Each tier gets a /24 per Availability Zone."
  type        = string
  default     = "10.10.0.0/16"
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && endswith(var.vpc_cidr, "/16")
    error_message = "Supply an IPv4 /16 CIDR block."
  }
}

variable "availability_zones" {
  description = "Two distinct Availability Zones. Null selects the first two available."
  type        = list(string)
  default     = null

  validation {
    condition = var.availability_zones == null ? true : (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2 &&
      alltrue([for zone in var.availability_zones : can(regex("^${var.region}[a-z]$", zone))])
    )
    error_message = "Supply exactly two distinct Availability Zones in the selected Region."
  }
}

variable "connectivity_mode" {
  description = "Outbound path for the app tier: nat (one NAT gateway per AZ) or endpoints (private AWS service endpoints only)."
  type        = string
  default     = "nat"
  nullable    = false

  validation {
    condition     = contains(["nat", "endpoints"], var.connectivity_mode)
    error_message = "Select nat or endpoints."
  }
}

variable "instance_type" {
  description = "EC2 instance type for the two app servers."
  type        = string
  default     = "t3.micro"
  nullable    = false
}

variable "ami_id" {
  description = "Amazon Linux 2023 x86_64 AMI. Null resolves the latest from the AWS public parameter."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id == null ? true : can(regex("^ami-[0-9a-f]{17}$", var.ami_id))
    error_message = "Supply a valid AMI ID or leave it null."
  }
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
  nullable    = false
}

variable "db_engine_version" {
  description = "PostgreSQL 16 major version or a specific minor release."
  type        = string
  default     = "16"
  nullable    = false

  validation {
    condition     = can(regex("^16(\\.[0-9]+)?$", var.db_engine_version))
    error_message = "The parameter group targets PostgreSQL 16."
  }
}

variable "db_multi_az" {
  description = "Run a standby RDS instance in the second Availability Zone."
  type        = bool
  default     = false
  nullable    = false
}

variable "backup_retention_days" {
  description = "RDS automated backup retention in days."
  type        = number
  default     = 1
  nullable    = false
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for Flow Logs and RDS logs."
  type        = number
  default     = 7
  nullable    = false
}

variable "deletion_protection" {
  description = "Protect RDS and the ALB from deletion, keep a final DB snapshot and stop buckets from being force-emptied."
  type        = bool
  default     = false
  nullable    = false
}

variable "certificate_arn" {
  description = "Existing ACM certificate for HTTPS on the ALB. Null serves plain HTTP."
  type        = string
  default     = null

  validation {
    condition     = var.certificate_arn == null ? true : can(regex("^arn:aws:acm:${var.region}:[0-9]{12}:certificate/[0-9a-f-]+$", var.certificate_arn))
    error_message = "Supply an ACM certificate ARN in the selected Region."
  }
}

variable "rds_ca_bundle" {
  description = "Regional RDS CA bundle (PEM) used by the app servers to verify the database certificate."
  type        = string
  nullable    = false

  validation {
    condition     = startswith(trimspace(var.rds_ca_bundle), "-----BEGIN CERTIFICATE-----") && endswith(trimspace(var.rds_ca_bundle), "-----END CERTIFICATE-----")
    error_message = "Supply the RDS regional CA bundle in PEM format."
  }
}

variable "enable_audit_trail" {
  description = "Create a multi-Region CloudTrail trail. Disable if the account already has one, since a second copy is charged."
  type        = bool
  default     = true
  nullable    = false
}
