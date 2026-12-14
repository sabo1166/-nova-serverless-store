# SNS alarm topic module

Creates an SNS topic with server-side encryption and optional email subscriptions.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "sns" {
  source = "../../modules/sns"

  topic_name      = "${var.project}-alarms"
  email_endpoints = var.alarm_email == "" ? [] : [var.alarm_email]
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `topic_name` | Name of the SNS topic. | `string` | - | **yes** |
| `kms_master_key_id` | KMS key (ID, ARN or alias) used for server-side encryption of the topic; null disables encryption. NOTE: CloudWatch alarms cannot publish to a topic encrypted with the AWS managed key `alias/aws/sns`; pass a customer managed key whose policy allows cloudwatch.amazonaws.com if alarm delivery matters. | `string` | `"alias/aws/sns"` | no |
| `email_endpoints` | Email addresses to subscribe. Each recipient must confirm the subscription by email. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|---|---|
| `topic_arn` | ARN of the topic (use it as a CloudWatch alarm action). |
| `topic_name` | Name of the topic. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Default `kms_master_key_id` is `alias/aws/sns`. CloudWatch alarms cannot publish to topics encrypted with that AWS managed key. If alarm delivery matters, pass a customer managed KMS key whose policy allows `cloudwatch.amazonaws.com`.
- Email recipients receive a confirmation message and must confirm before they get notifications.
