output "bus_name" {
  description = "Name of the event bus (for PutEvents calls)."
  value       = aws_cloudwatch_event_bus.this.name
}

output "bus_arn" {
  description = "ARN of the event bus (for IAM policies)."
  value       = aws_cloudwatch_event_bus.this.arn
}
