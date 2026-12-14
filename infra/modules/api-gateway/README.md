# HTTP API module

Creates an API Gateway HTTP API with CORS, a Cognito JWT authorizer, Lambda proxy integrations, routes, an access-logged `$default` stage and the Lambda invoke permissions.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "api_gateway" {
  source = "../../modules/api-gateway"

  name                  = "${var.project}-store-api"
  cors_allowed_origins  = concat(["https://${module.cloudfront.domain_name}"], var.extra_cors_origins)
  jwt_issuer            = module.cognito.issuer_url
  jwt_audience          = [module.cognito.client_id]
  access_log_group_name = "/aws/apigateway/${var.project}-store-api"
  log_retention_days    = var.log_retention_days

  lambda_functions = {
    for key in local.api_function_keys : key => {
      function_name = module.lambda.function_names[key]
      invoke_arn    = module.lambda.invoke_arns[key]
    }
  }

  routes = local.routes
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name` | Name of the HTTP API. | `string` | - | **yes** |
| `cors_allowed_origins` | Browser origins allowed to call the API. | `list(string)` | - | **yes** |
| `cors_allowed_methods` | HTTP methods allowed by CORS. | `list(string)` | `["GET", "POST", "DELETE", "OPTIONS"]` | no |
| `cors_allowed_headers` | Request headers allowed by CORS. | `list(string)` | `["authorization", "content-type"]` | no |
| `cors_max_age` | Seconds browsers may cache the CORS preflight response. | `number` | `3600` | no |
| `jwt_issuer` | Issuer URL of the JWT authorizer (the Cognito user pool issuer). | `string` | - | **yes** |
| `jwt_audience` | Accepted JWT audiences (the Cognito app client IDs). | `list(string)` | - | **yes** |
| `lambda_functions` | Functions that back routes, keyed by a caller-chosen key (referenced by `routes`). | `map(object)` | - | **yes** |
| `routes` | Routes keyed by route key (e.g. `GET /products/{id}`). `function` is a key of `lambda_functions`; `authorized` requires a valid JWT. | `map(object)` | - | **yes** |
| `access_log_group_name` | Name of the CloudWatch log group that receives access logs. | `string` | - | **yes** |
| `log_retention_days` | Retention of the access log group. | `number` | `30` | no |
| `throttling_burst_limit` | Default route burst limit. | `number` | `100` | no |
| `throttling_rate_limit` | Default route steady-state requests per second. | `number` | `50` | no |

## Outputs

| Name | Description |
|---|---|
| `api_id` | ID of the HTTP API (CloudWatch dimension `ApiId`). |
| `api_endpoint` | Base URL of the API. |
| `execution_arn` | Execution ARN of the API. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- A route is public only if it sets `authorized = false`; everything else requires a valid JWT.
- Lambda permissions are scoped to this API's execution ARN.
- CORS origins are an input, so the module does not depend on CloudFront.
