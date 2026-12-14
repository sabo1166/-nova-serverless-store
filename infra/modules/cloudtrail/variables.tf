variable "trail_name" {
  description = "Name of the trail."
  type        = string
}

variable "bucket_id" {
  description = "Name of the bucket that receives the logs (from the s3 module `bucket_id`, created with create_bucket_policy = false)."
  type        = string
}

variable "bucket_arn" {
  description = "ARN of the log bucket."
  type        = string
}

variable "bucket_base_policy_json" {
  description = "Policy document this module extends with CloudTrail write access (the s3 module `secure_transport_policy_json`)."
  type        = string
}

variable "is_multi_region_trail" {
  description = "Record events from all regions."
  type        = bool
  default     = true
}

variable "include_global_service_events" {
  description = "Record global service events such as IAM."
  type        = bool
  default     = true
}

variable "enable_log_file_validation" {
  description = "Create digest files so log tampering can be detected."
  type        = bool
  default     = true
}
