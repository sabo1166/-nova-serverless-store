variable "oac_name" {
  description = "Name of the origin access control."
  type        = string
}

variable "comment" {
  description = "Description shown on the distribution."
  type        = string
}

variable "web_acl_arn" {
  description = "ARN of a WAFv2 web ACL (scope CLOUDFRONT) to attach, or null for none."
  type        = string
  default     = null
}

variable "origin_bucket_id" {
  description = "Name of the private S3 bucket that holds the site (from the s3 module `bucket_id`)."
  type        = string
}

variable "origin_bucket_arn" {
  description = "ARN of the origin bucket."
  type        = string
}

variable "origin_bucket_regional_domain_name" {
  description = "Regional domain name of the origin bucket."
  type        = string
}

variable "origin_bucket_base_policy_json" {
  description = "Policy document that this module extends with read access for the distribution (the s3 module `secure_transport_policy_json`)."
  type        = string
}

variable "origin_id" {
  description = "Identifier of the S3 origin inside the distribution."
  type        = string
  default     = "s3-frontend"
}

variable "default_root_object" {
  description = "Object served for requests to the root URL."
  type        = string
  default     = "index.html"
}

variable "price_class" {
  description = "CloudFront price class."
  type        = string
  default     = "PriceClass_100"
}

variable "cache_policy_name" {
  description = "Name of an AWS managed cache policy."
  type        = string
  default     = "Managed-CachingOptimized"
}

variable "response_headers_policy_name" {
  description = "Name of an AWS managed response headers policy."
  type        = string
  default     = "Managed-SecurityHeadersPolicy"
}
