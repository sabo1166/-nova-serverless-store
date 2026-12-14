# WAFv2 web ACL module

Creates a web ACL with a per-IP rate limit and the AWS managed Common rule set.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "waf" {
  source = "../../modules/waf"

  # WAF web ACLs for CloudFront must be created in us-east-1.
  providers = {
    aws = aws.us_east_1
  }

  name               = "${var.project}-frontend-waf"
  rate_limit         = var.waf_rate_limit
  metric_name_prefix = var.project
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name` | Name of the web ACL (also its overall CloudWatch metric name). | `string` | - | **yes** |
| `scope` | CLOUDFRONT or REGIONAL. CLOUDFRONT web ACLs must be created with an AWS provider configured for us-east-1. | `string` | `"CLOUDFRONT"` | no |
| `rate_limit` | Requests per 5 minutes per IP before the rate-limit rule blocks. | `number` | `2000` | no |
| `metric_name_prefix` | Prefix of the per-rule CloudWatch metric names (`<prefix>-rate-limit`, `<prefix>-managed-common`). | `string` | - | **yes** |

## Outputs

| Name | Description |
|---|---|
| `web_acl_arn` | ARN of the web ACL (attach it to a CloudFront distribution). |
| `web_acl_name` | Name of the web ACL. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- For `scope = "CLOUDFRONT"` call the module with an AWS provider configured for `us-east-1`: `providers = { aws = aws.us_east_1 }`.
