variable "bucket_name" {
  description = "Globally unique private application bucket name."
  type        = string
  nullable    = false

  validation {
    condition     = length(var.bucket_name) <= 63 && can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.bucket_name))
    error_message = "Use a lowercase S3 bucket name of at most 63 characters without dots."
  }
}

variable "disposable" {
  description = "Whether DEV data may be purged during teardown."
  type        = bool
  nullable    = false
}
