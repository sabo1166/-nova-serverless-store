variable "topic_name" {
  description = "Name of the SNS topic."
  type        = string
}

variable "kms_master_key_id" {
  description = <<-EOT
    KMS key (ID, ARN or alias) used for server-side encryption of the topic; null disables encryption.
    NOTE: CloudWatch alarms cannot publish to a topic encrypted with the AWS managed key `alias/aws/sns`;
    pass a customer managed key whose policy allows cloudwatch.amazonaws.com if alarm delivery matters.
  EOT
  type        = string
  default     = "alias/aws/sns"
}

variable "email_endpoints" {
  description = "Email addresses to subscribe. Each recipient must confirm the subscription by email."
  type        = list(string)
  default     = []
}
