variable "aws_region" {
  description = "Region for the state bucket."
  type        = string
  default     = "eu-west-3"
}

variable "expected_account_id" {
  description = "AWS account ID independently checked by the operator."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "Provide a 12-digit AWS account ID."
  }
}
