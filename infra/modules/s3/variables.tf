variable "bucket_name" {
  description = "Globally unique bucket name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "bucket_name must be a valid S3 bucket name (3-63 chars, lowercase letters, digits, dots, hyphens)."
  }
}

variable "force_destroy" {
  description = "Allow Terraform to delete the bucket even if it contains objects."
  type        = bool
  default     = false
}

variable "create_bucket_policy" {
  description = <<-EOT
    true: the module attaches a bucket policy that only denies non-TLS access.
    false: no policy is attached; the caller (cloudfront / cloudtrail module) attaches one built from the
    `secure_transport_policy_json` output, because a bucket can have only one policy and the access
    statements need the caller's own resource ARNs.
  EOT
  type        = bool
  default     = true
}

variable "expiration_days" {
  description = "Delete objects after this many days. null disables the lifecycle rule."
  type        = number
  default     = null
}

variable "noncurrent_version_expiration_days" {
  description = "Delete noncurrent object versions after this many days. Only used with `expiration_days`."
  type        = number
  default     = null
}
