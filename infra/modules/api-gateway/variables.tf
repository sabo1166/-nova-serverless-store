variable "name" {
  description = "Name of the HTTP API."
  type        = string
}

variable "cors_allowed_origins" {
  description = "Browser origins allowed to call the API."
  type        = list(string)
}

variable "cors_allowed_methods" {
  description = "HTTP methods allowed by CORS."
  type        = list(string)
  default     = ["GET", "POST", "DELETE", "OPTIONS"]
}

variable "cors_allowed_headers" {
  description = "Request headers allowed by CORS."
  type        = list(string)
  default     = ["authorization", "content-type"]
}

variable "cors_max_age" {
  description = "Seconds browsers may cache the CORS preflight response."
  type        = number
  default     = 3600
}

variable "jwt_issuer" {
  description = "Issuer URL of the JWT authorizer (the Cognito user pool issuer)."
  type        = string
}

variable "jwt_audience" {
  description = "Accepted JWT audiences (the Cognito app client IDs)."
  type        = list(string)
}

variable "lambda_functions" {
  description = "Functions that back routes, keyed by a caller-chosen key (referenced by `routes`)."
  type = map(object({
    function_name = string
    invoke_arn    = string
  }))
}

variable "routes" {
  description = "Routes keyed by route key (e.g. `GET /products/{id}`). `function` is a key of `lambda_functions`; `authorized` requires a valid JWT."
  type = map(object({
    function   = string
    authorized = optional(bool, true)
  }))
}

variable "access_log_group_name" {
  description = "Name of the CloudWatch log group that receives access logs."
  type        = string
}

variable "log_retention_days" {
  description = "Retention of the access log group."
  type        = number
  default     = 30
}

variable "throttling_burst_limit" {
  description = "Default route burst limit."
  type        = number
  default     = 100
}

variable "throttling_rate_limit" {
  description = "Default route steady-state requests per second."
  type        = number
  default     = 50
}
