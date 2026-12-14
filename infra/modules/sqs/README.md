# SQS queue with dead-letter queue module

Creates a queue encrypted with SQS-managed keys and a dead-letter queue that receives messages after `max_receive_count` failed receives.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "sqs" {
  source = "../../modules/sqs"

  queue_name = "${var.project}-orders-queue"
  dlq_name   = "${var.project}-orders-dlq"
  # Must be >= the order processor Lambda timeout.
  visibility_timeout_seconds = 60
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `queue_name` | Name of the main queue. | `string` | - | **yes** |
| `dlq_name` | Name of the dead-letter queue. | `string` | - | **yes** |
| `visibility_timeout_seconds` | Visibility timeout of the main queue. Must be >= the timeout of the Lambda that consumes it. | `number` | `30` | no |
| `max_receive_count` | Receives of a message before it is moved to the dead-letter queue. | `number` | `3` | no |
| `dlq_message_retention_seconds` | How long the dead-letter queue keeps messages. | `number` | `1209600` | no |

## Outputs

| Name | Description |
|---|---|
| `queue_arn` | ARN of the main queue. |
| `queue_url` | URL of the main queue. |
| `queue_name` | Name of the main queue. |
| `dlq_arn` | ARN of the dead-letter queue. |
| `dlq_name` | Name of the dead-letter queue (used for the CloudWatch alarm dimension). |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Keep `visibility_timeout_seconds` at least as large as the timeout of the Lambda that consumes the queue.
