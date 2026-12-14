output "user_pool_id" {
  description = "Cognito user pool ID."
  value       = aws_cognito_user_pool.this.id
}

output "user_pool_arn" {
  description = "Cognito user pool ARN."
  value       = aws_cognito_user_pool.this.arn
}

output "client_id" {
  description = "App client ID of the web client (the JWT audience)."
  value       = aws_cognito_user_pool_client.web.id
}

output "issuer_url" {
  description = "Token issuer URL, for JWT authorizers."
  value       = "https://${aws_cognito_user_pool.this.endpoint}"
}
