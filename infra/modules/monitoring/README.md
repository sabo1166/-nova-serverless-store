# CloudWatch alarms module

Creates an error alarm per Lambda function, an alarm for a non-empty dead-letter queue and an alarm for API Gateway 5xx responses.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix           = var.project
  alarm_actions         = [module.sns.topic_arn]
  lambda_function_names = module.lambda.function_names
  dlq_name              = module.sqs.dlq_name
  api_id                = module.api_gateway.api_id
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name_prefix` | Prefix of the API alarm name (`<name_prefix>-api-5xx`). | `string` | - | **yes** |
| `alarm_actions` | ARNs notified when an alarm fires (e.g. the SNS topic). | `list(string)` | - | **yes** |
| `lambda_function_names` | Functions to watch, keyed by a stable key. One `<function>-errors` alarm is created for each. | `map(string)` | - | **yes** |
| `dlq_name` | Name of the dead-letter queue to watch (alarm `<dlq_name>-not-empty`). | `string` | - | **yes** |
| `api_id` | ID of the HTTP API whose 5xx responses are watched. | `string` | - | **yes** |
| `api_5xx_threshold` | 5xx responses per 5 minutes above which the API alarm fires. | `number` | `5` | no |

## Outputs

| Name | Description |
|---|---|
| `alarm_arns` | ARNs of every alarm created, keyed by a descriptive id. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Alarms notify `alarm_actions`. A topic encrypted with the AWS managed key `alias/aws/sns` cannot receive CloudWatch alarm notifications (see the `sns` module).
