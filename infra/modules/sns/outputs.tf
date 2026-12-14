output "topic_arn" {
  description = "ARN of the topic (use it as a CloudWatch alarm action)."
  value       = aws_sns_topic.this.arn
}

output "topic_name" {
  description = "Name of the topic."
  value       = aws_sns_topic.this.name
}
