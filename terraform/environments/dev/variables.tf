variable "expected_account_id" {
  description = "Independently confirmed AWS account ID."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Supply a 12-digit AWS account ID."
  }
}

variable "connectivity_mode" {
  description = "Endpoint-only private access or one approved NAT gateway."
  type        = string
  default     = "endpoints"
  nullable    = false

  validation {
    condition     = contains(["endpoints", "nat"], var.connectivity_mode)
    error_message = "Select endpoints or nat."
  }
}

variable "availability_zones" {
  description = "Optional ordered pair of distinct, available Paris AZ names."
  type        = list(string)
  default     = null

  validation {
    condition = var.availability_zones == null ? true : (
      length(distinct(var.availability_zones)) == 2 &&
      length(var.availability_zones) == 2 &&
      alltrue([for zone in var.availability_zones : can(regex("^eu-west-3[a-z]$", zone))])
    )
    error_message = "Supply exactly two distinct eu-west-3 Availability Zone names."
  }
}

variable "ami_id" {
  description = "Optional reviewed official Amazon Linux 2023 x86_64 AMI for reproducible builds."
  type        = string
  default     = null

  validation {
    condition     = var.ami_id == null ? true : can(regex("^ami-[0-9a-f]{17}$", var.ami_id))
    error_message = "Provide a current EC2 AMI ID, or leave it null for AWS's AL2023 public parameter."
  }
}

variable "db_engine_version" {
  description = "PostgreSQL 16 major series or an approved minor release."
  type        = string
  default     = "16"
  nullable    = false

  validation {
    condition     = can(regex("^16(\\.[0-9]+)?$", var.db_engine_version))
    error_message = "The database parameter group requires PostgreSQL 16."
  }
}

variable "certificate_arn" {
  description = "Existing issued ACM certificate in Paris, or null for the temporary HTTP demonstration."
  type        = string
  default     = null

  validation {
    condition     = var.certificate_arn == null ? true : can(regex("^arn:aws:acm:eu-west-3:[0-9]{12}:certificate/[0-9a-f-]+$", var.certificate_arn))
    error_message = "Provide an ACM certificate ARN in eu-west-3."
  }
}

variable "rds_ca_bundle" {
  description = "Public regional RDS CA bundle obtained from the official AWS trust store."
  type        = string
  nullable    = false

  validation {
    condition     = startswith(trimspace(var.rds_ca_bundle), "-----BEGIN CERTIFICATE-----") && endswith(trimspace(var.rds_ca_bundle), "-----END CERTIFICATE-----")
    error_message = "Supply the public RDS regional CA bundle in PEM format."
  }
}

variable "enable_audit_trail" {
  description = "Create the account's management-events CloudTrail trail. Set false if the account already has a trail recording management events, which would make this one a paid copy."
  type        = bool
  default     = true
  nullable    = false
}
