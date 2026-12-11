variable "bucket_name" {
  description = "Globally unique private application bucket name."
  type        = string
  nullable    = false
}

variable "disposable" {
  description = "Whether DEV data may be purged during teardown."
  type        = bool
  nullable    = false
}
