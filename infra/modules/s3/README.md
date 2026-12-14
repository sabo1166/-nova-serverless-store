# Private S3 bucket module

Creates a bucket with the project's security baseline: all four Block Public Access settings, versioning, SSE-S3 (AES-256) encryption and a TLS-only policy. Optional age-based lifecycle rule.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "s3_frontend" {
  source = "../../modules/s3"

  bucket_name = local.frontend_bucket_name
  # The CloudFront module attaches the bucket policy (needs the distribution ARN).
  create_bucket_policy = false
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `bucket_name` | Globally unique bucket name. | `string` | - | **yes** |
| `force_destroy` | Allow Terraform to delete the bucket even if it contains objects. | `bool` | `false` | no |
| `create_bucket_policy` | true: the module attaches a bucket policy that only denies non-TLS access. false: no policy is attached; the caller (cloudfront / cloudtrail module) attaches one built from the `secure_transport_policy_json` output, because a bucket can have only one policy and the access statements need the caller's own resource ARNs. | `bool` | `true` | no |
| `expiration_days` | Delete objects after this many days. null disables the lifecycle rule. | `number` | `null` | no |
| `noncurrent_version_expiration_days` | Delete noncurrent object versions after this many days. Only used with `expiration_days`. | `number` | `null` | no |

## Outputs

| Name | Description |
|---|---|
| `bucket_id` | Bucket name. Resolves only after Block Public Access is in place, so a policy attached by the caller is always applied after it. |
| `bucket_arn` | Bucket ARN. |
| `bucket_regional_domain_name` | Regional domain name, used as a CloudFront S3 origin. |
| `secure_transport_policy_json` | Policy document that denies non-TLS access. Pass it as the base of the bucket policy when `create_bucket_policy` is false. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Set `create_bucket_policy = false` when another module must add statements (CloudFront access, CloudTrail delivery). That module builds its policy from `secure_transport_policy_json`, so the TLS-only rule is never lost and no circular dependency appears.
- `bucket_id` resolves only after Block Public Access is configured, so policies attached by callers always apply after it.
