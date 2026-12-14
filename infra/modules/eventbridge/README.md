# EventBridge custom bus module

Creates a custom event bus. Rules and targets can be attached by consumers of the bus.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "eventbridge" {
  source = "../../modules/eventbridge"

  bus_name = "${upper(var.project)}-Order-Events"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `bus_name` | Name of the custom event bus. | `string` | - | **yes** |

## Outputs

| Name | Description |
|---|---|
| `bus_name` | Name of the event bus (for PutEvents calls). |
| `bus_arn` | ARN of the event bus (for IAM policies). |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`
