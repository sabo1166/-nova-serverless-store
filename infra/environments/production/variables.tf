variable "aws_region" {
  description = "AWS region for all regional resources."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name, used as a prefix for resource names."
  type        = string
  default     = "nova"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project))
    error_message = "project must be 2-21 chars: lowercase letters, digits, hyphens; starting with a letter."
  }
}

variable "environment" {
  description = "Deployment environment name (tag and bucket naming)."
  type        = string
  default     = "prod"
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for Lambda and API access logs."
  type        = number
  default     = 30
}

variable "waf_rate_limit" {
  description = "Max requests per 5 minutes per IP before the WAF blocks."
  type        = number
  default     = 2000
}

variable "alarm_email" {
  description = "Email subscribed to the alarm SNS topic. Leave empty to skip the subscription."
  type        = string
  default     = ""
}

variable "extra_cors_origins" {
  description = "Additional browser origins allowed by the API (e.g. http://localhost:5173 for local dev)."
  type        = list(string)
  default     = ["http://localhost:5173"]
}
