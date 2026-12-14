output "function_names" {
  description = "Function names keyed by the keys of `functions`."
  value       = { for key, fn in aws_lambda_function.this : key => fn.function_name }
}

output "function_arns" {
  description = "Function ARNs keyed by the keys of `functions`."
  value       = { for key, fn in aws_lambda_function.this : key => fn.arn }
}

output "invoke_arns" {
  description = "Invoke ARNs (for API Gateway integrations) keyed by the keys of `functions`."
  value       = { for key, fn in aws_lambda_function.this : key => fn.invoke_arn }
}

output "log_group_names" {
  description = "CloudWatch log group names keyed by the keys of `functions`."
  value       = { for key, group in aws_cloudwatch_log_group.this : key => group.name }
}
