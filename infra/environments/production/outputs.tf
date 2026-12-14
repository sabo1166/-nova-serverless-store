output "api_url" {
  description = "Base URL of the HTTP API (nova-store-api)."
  value       = module.api_gateway.api_endpoint
}

output "cloudfront_domain" {
  description = "Public domain of the storefront."
  value       = module.cloudfront.domain_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID (used for cache invalidation)."
  value       = module.cloudfront.distribution_id
}

output "frontend_bucket" {
  description = "S3 bucket that holds the React build."
  value       = module.s3_frontend.bucket_id
}

output "user_pool_id" {
  description = "Cognito user pool ID."
  value       = module.cognito.user_pool_id
}

output "user_pool_client_id" {
  description = "Cognito app client ID for the web app."
  value       = module.cognito.client_id
}

output "aws_region" {
  description = "Region the stack is deployed in."
  value       = var.aws_region
}
