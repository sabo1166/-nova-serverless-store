output "alarm_arns" {
  description = "ARNs of every alarm created, keyed by a descriptive id."
  value = merge(
    { for key, alarm in aws_cloudwatch_metric_alarm.lambda_errors : "lambda-${key}" => alarm.arn },
    {
      dlq     = aws_cloudwatch_metric_alarm.dlq_not_empty.arn
      api-5xx = aws_cloudwatch_metric_alarm.api_5xx.arn
    }
  )
}
