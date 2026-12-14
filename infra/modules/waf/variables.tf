variable "name" {
  description = "Name of the web ACL (also its overall CloudWatch metric name)."
  type        = string
}

variable "scope" {
  description = "CLOUDFRONT or REGIONAL. CLOUDFRONT web ACLs must be created with an AWS provider configured for us-east-1."
  type        = string
  default     = "CLOUDFRONT"

  validation {
    condition     = contains(["CLOUDFRONT", "REGIONAL"], var.scope)
    error_message = "scope must be CLOUDFRONT or REGIONAL."
  }
}

variable "rate_limit" {
  description = "Requests per 5 minutes per IP before the rate-limit rule blocks."
  type        = number
  default     = 2000
}

variable "metric_name_prefix" {
  description = "Prefix of the per-rule CloudWatch metric names (`<prefix>-rate-limit`, `<prefix>-managed-common`)."
  type        = string
}
