variable "name_prefix" {
  description = "Prefix for resource names: the pool is `<name_prefix>-users`, the app client `<name_prefix>-web`."
  type        = string
}

variable "password_minimum_length" {
  description = "Minimum password length."
  type        = number
  default     = 12
}

variable "access_token_validity_minutes" {
  description = "Access token lifetime in minutes."
  type        = number
  default     = 60
}

variable "id_token_validity_minutes" {
  description = "ID token lifetime in minutes."
  type        = number
  default     = 60
}

variable "refresh_token_validity_days" {
  description = "Refresh token lifetime in days."
  type        = number
  default     = 30
}
