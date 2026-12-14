variable "queue_name" {
  description = "Name of the main queue."
  type        = string
}

variable "dlq_name" {
  description = "Name of the dead-letter queue."
  type        = string
}

variable "visibility_timeout_seconds" {
  description = "Visibility timeout of the main queue. Must be >= the timeout of the Lambda that consumes it."
  type        = number
  default     = 30
}

variable "max_receive_count" {
  description = "Receives of a message before it is moved to the dead-letter queue."
  type        = number
  default     = 3
}

variable "dlq_message_retention_seconds" {
  description = "How long the dead-letter queue keeps messages."
  type        = number
  default     = 1209600 # 14 days
}
