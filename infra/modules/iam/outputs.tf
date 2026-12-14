output "role_arns" {
  description = "Execution role ARNs keyed by the keys of `lambda_roles`. Available only after the role's policy is attached."
  value       = { for key, role in aws_iam_role.this : key => role.arn }

  # Consumers (the Lambda functions) must not be created before the inline policy exists.
  depends_on = [aws_iam_role_policy.this]
}

output "role_names" {
  description = "Execution role names keyed by the keys of `lambda_roles`."
  value       = { for key, role in aws_iam_role.this : key => role.name }
}
