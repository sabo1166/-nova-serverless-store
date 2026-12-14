# Lambda IAM roles module

Creates one execution role and one inline least-privilege policy per Lambda function.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "iam" {
  source = "../../modules/iam"

  lambda_roles = {
    for key, fn in local.functions : key => {
      function_name = fn.name
      statements    = local.function_policies[key]
    }
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `lambda_roles` | One execution role per Lambda function, keyed by a caller-chosen key. `statements` are the least-privilege Allow statements (actions + resources) for that function. Permission to write to the function's own CloudWatch log group (/aws/lambda/<function_name>) is added automatically. | `map(object)` | - | **yes** |

## Outputs

| Name | Description |
|---|---|
| `role_arns` | Execution role ARNs keyed by the keys of `lambda_roles`. Available only after the role's policy is attached. |
| `role_names` | Execution role names keyed by the keys of `lambda_roles`. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Each policy contains only the statements you pass plus `logs:CreateLogStream` / `logs:PutLogEvents` on the function's own log group. No wildcards are added.
- The log group ARN is built from the function name (not read from the lambda module), so `iam` and `lambda` do not depend on each other in both directions.
- `role_arns` resolves only after the inline policy is attached, so a function is never created with a role that cannot yet do anything.
