variable "lambda_roles" {
  description = <<-EOT
    One execution role per Lambda function, keyed by a caller-chosen key. `statements` are the
    least-privilege Allow statements (actions + resources) for that function. Permission to write
    to the function's own CloudWatch log group (/aws/lambda/<function_name>) is added automatically.
  EOT
  type = map(object({
    function_name = string
    statements = list(object({
      actions   = list(string)
      resources = list(string)
    }))
  }))
}
