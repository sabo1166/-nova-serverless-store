variable "functions" {
  description = <<-EOT
    Lambda functions to create, keyed by a caller-chosen key.
    - function_name: AWS function name (the log group is /aws/lambda/<function_name>)
    - source_file:   path to the handler source file (packaged as its basename, e.g. handler.py)
    - role_arn:      execution role (from the iam module)
    - environment:   plain-text environment variables (never put secrets here)
  EOT
  type = map(object({
    function_name = string
    source_file   = string
    role_arn      = string
    timeout       = optional(number, 10)
    memory_size   = optional(number, 256)
    environment   = optional(map(string), {})
  }))
}

variable "shared_source_files" {
  description = "Files bundled into every function package next to its source file (shared helpers)."
  type        = list(string)
  default     = []
}

variable "build_dir" {
  description = "Directory where the deployment zips are written. Use a path relative to the root module so saved plans stay portable."
  type        = string
}

variable "runtime" {
  description = "Lambda runtime for every function."
  type        = string
  default     = "python3.12"
}

variable "handler" {
  description = "Handler entry point (`<file>.<function>`), identical for every function."
  type        = string
  default     = "handler.handler"
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for each function's log group."
  type        = number
  default     = 30
}

variable "event_source_mappings" {
  description = <<-EOT
    SQS (or other stream) triggers, keyed by a caller-chosen key. `function` is a key of `functions`.
    Lives here, not in the sqs module, so that sqs and lambda never depend on each other.
  EOT
  type = map(object({
    function                = string
    event_source_arn        = string
    batch_size              = optional(number, 10)
    function_response_types = optional(list(string), [])
  }))
  default = {}
}
