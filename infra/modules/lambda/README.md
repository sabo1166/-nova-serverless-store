# Lambda functions module

Packages Python handlers into zips and creates the functions, their log groups and optional event source mappings.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "lambda" {
  source = "../../modules/lambda"

  functions = {
    for key, fn in local.functions : key => {
      function_name = fn.name
      source_file   = "${local.backend_dir}/${fn.dir}/handler.py"
      role_arn      = module.iam.role_arns[key]
      timeout       = fn.timeout
      memory_size   = 256
      environment   = fn.env
    }
  }

  # Shared helpers are bundled into every function package.
  shared_source_files = ["${local.backend_dir}/common/common.py"]
  build_dir           = local.build_dir
  log_retention_days  = var.log_retention_days

  event_source_mappings = {
    orders = {
      function                = "order_processor"
      event_source_arn        = module.sqs.queue_arn
      batch_size              = 10
      function_response_types = ["ReportBatchItemFailures"]
    }
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `functions` | Lambda functions to create, keyed by a caller-chosen key. - function_name: AWS function name (the log group is /aws/lambda/<function_name>) - source_file:   path to the handler source file (packaged as its basename, e.g. handler.py) - role_arn:      execution role (from the iam module) - environment:   plain-text environment variables (never put secrets here) | `map(object)` | - | **yes** |
| `shared_source_files` | Files bundled into every function package next to its source file (shared helpers). | `list(string)` | `[]` | no |
| `build_dir` | Directory where the deployment zips are written. Use a path relative to the root module so saved plans stay portable. | `string` | - | **yes** |
| `runtime` | Lambda runtime for every function. | `string` | `"python3.12"` | no |
| `handler` | Handler entry point (`<file>.<function>`), identical for every function. | `string` | `"handler.handler"` | no |
| `log_retention_days` | CloudWatch Logs retention for each function's log group. | `number` | `30` | no |
| `event_source_mappings` | SQS (or other stream) triggers, keyed by a caller-chosen key. `function` is a key of `functions`. Lives here, not in the sqs module, so that sqs and lambda never depend on each other. | `map(object)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| `function_names` | Function names keyed by the keys of `functions`. |
| `function_arns` | Function ARNs keyed by the keys of `functions`. |
| `invoke_arns` | Invoke ARNs (for API Gateway integrations) keyed by the keys of `functions`. |
| `log_group_names` | CloudWatch log group names keyed by the keys of `functions`. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`, `archive` `~> 2.6`

## Notes

- Each zip contains the function's `source_file` plus every file in `shared_source_files`, at the zip root.
- Pass `build_dir` relative to the root module (`${path.root}/.build`) so a saved plan is valid on another runner at the same checkout path.
- `event_source_mappings` lives here (not in `sqs`) so the `sqs` and `lambda` modules never depend on each other.
- Environment variables are stored in plain text: never put secrets in `environment`.
