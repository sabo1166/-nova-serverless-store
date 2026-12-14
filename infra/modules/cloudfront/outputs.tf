output "distribution_id" {
  description = "Distribution ID (for cache invalidations)."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "Distribution ARN."
  value       = aws_cloudfront_distribution.this.arn
}

output "domain_name" {
  description = "Public domain name of the distribution (dxxxx.cloudfront.net)."
  value       = aws_cloudfront_distribution.this.domain_name
}
