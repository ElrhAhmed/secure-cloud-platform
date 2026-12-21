variable "name" {
  description = "Environment-qualified trail name."
  type        = string
  nullable    = false
}

variable "account_id" {
  description = "Operator-confirmed AWS account ID that owns the trail and bucket."
  type        = string
  nullable    = false
}

variable "region" {
  description = "Home Region of the trail and its bucket."
  type        = string
  nullable    = false
}

variable "force_destroy" {
  description = "Allow Terraform to delete the bucket while it still holds objects."
  type        = bool
  nullable    = false
}

variable "log_retention_days" {
  description = "Days before CloudTrail log files expire from the bucket."
  type        = number
  default     = 90
  nullable    = false

  validation {
    condition     = var.log_retention_days >= 1
    error_message = "Retain CloudTrail log files for at least one day."
  }
}
