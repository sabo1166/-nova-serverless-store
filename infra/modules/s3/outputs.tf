output "bucket_id" {
  description = "Bucket name. Resolves only after Block Public Access is in place, so a policy attached by the caller is always applied after it."
  value       = aws_s3_bucket.this.id

  depends_on = [aws_s3_bucket_public_access_block.this]
}

output "bucket_arn" {
  description = "Bucket ARN."
  value       = aws_s3_bucket.this.arn
}

output "bucket_regional_domain_name" {
  description = "Regional domain name, used as a CloudFront S3 origin."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "secure_transport_policy_json" {
  description = "Policy document that denies non-TLS access. Pass it as the base of the bucket policy when `create_bucket_policy` is false."
  value       = data.aws_iam_policy_document.secure_transport.json
}
