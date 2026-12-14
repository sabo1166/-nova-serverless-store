variable "name_prefix" {
  description = "Prefix of the API alarm name (`<name_prefix>-api-5xx`)."
  type        = string
}

variable "alarm_actions" {
  description = "ARNs notified when an alarm fires (e.g. the SNS topic)."
  type        = list(string)
}

variable "lambda_function_names" {
  description = "Functions to watch, keyed by a stable key. One `<function>-errors` alarm is created for each."
  type        = map(string)
}

variable "dlq_name" {
  description = "Name of the dead-letter queue to watch (alarm `<dlq_name>-not-empty`)."
  type        = string
}

variable "api_id" {
  description = "ID of the HTTP API whose 5xx responses are watched."
  type        = string
}

variable "api_5xx_threshold" {
  description = "5xx responses per 5 minutes above which the API alarm fires."
  type        = number
  default     = 5
}
