# CloudFront distribution for a private S3 site module

Creates an origin access control, a distribution (HTTPS redirect, compression, managed cache and security-header policies, single-page-app error fallback) and the S3 bucket policy that lets only this distribution read the bucket.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "cloudfront" {
  source = "../../modules/cloudfront"

  oac_name    = "${var.project}-frontend-oac"
  comment     = "${var.project} storefront"
  web_acl_arn = module.waf.web_acl_arn

  origin_bucket_id                   = module.s3_frontend.bucket_id
  origin_bucket_arn                  = module.s3_frontend.bucket_arn
  origin_bucket_regional_domain_name = module.s3_frontend.bucket_regional_domain_name
  origin_bucket_base_policy_json     = module.s3_frontend.secure_transport_policy_json
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `oac_name` | Name of the origin access control. | `string` | - | **yes** |
| `comment` | Description shown on the distribution. | `string` | - | **yes** |
| `web_acl_arn` | ARN of a WAFv2 web ACL (scope CLOUDFRONT) to attach, or null for none. | `string` | `null` | no |
| `origin_bucket_id` | Name of the private S3 bucket that holds the site (from the s3 module `bucket_id`). | `string` | - | **yes** |
| `origin_bucket_arn` | ARN of the origin bucket. | `string` | - | **yes** |
| `origin_bucket_regional_domain_name` | Regional domain name of the origin bucket. | `string` | - | **yes** |
| `origin_bucket_base_policy_json` | Policy document that this module extends with read access for the distribution (the s3 module `secure_transport_policy_json`). | `string` | - | **yes** |
| `origin_id` | Identifier of the S3 origin inside the distribution. | `string` | `"s3-frontend"` | no |
| `default_root_object` | Object served for requests to the root URL. | `string` | `"index.html"` | no |
| `price_class` | CloudFront price class. | `string` | `"PriceClass_100"` | no |
| `cache_policy_name` | Name of an AWS managed cache policy. | `string` | `"Managed-CachingOptimized"` | no |
| `response_headers_policy_name` | Name of an AWS managed response headers policy. | `string` | `"Managed-SecurityHeadersPolicy"` | no |

## Outputs

| Name | Description |
|---|---|
| `distribution_id` | Distribution ID (for cache invalidations). |
| `distribution_arn` | Distribution ARN. |
| `domain_name` | Public domain name of the distribution (dxxxx.cloudfront.net). |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- The bucket policy lives here because it needs the distribution ARN while the distribution needs the bucket: placing it here keeps the module graph acyclic.
- Uses the default `*.cloudfront.net` certificate. Add an ACM certificate and aliases when a custom domain is needed.
