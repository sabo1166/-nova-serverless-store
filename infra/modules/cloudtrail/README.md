# CloudTrail audit trail module

Creates a multi-region trail with log file validation and the bucket policy that lets CloudTrail write to the log bucket.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "cloudtrail" {
  source = "../../modules/cloudtrail"

  trail_name              = "${var.project}-audit"
  bucket_id               = module.s3_trail.bucket_id
  bucket_arn              = module.s3_trail.bucket_arn
  bucket_base_policy_json = module.s3_trail.secure_transport_policy_json
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `trail_name` | Name of the trail. | `string` | - | **yes** |
| `bucket_id` | Name of the bucket that receives the logs (from the s3 module `bucket_id`, created with create_bucket_policy = false). | `string` | - | **yes** |
| `bucket_arn` | ARN of the log bucket. | `string` | - | **yes** |
| `bucket_base_policy_json` | Policy document this module extends with CloudTrail write access (the s3 module `secure_transport_policy_json`). | `string` | - | **yes** |
| `is_multi_region_trail` | Record events from all regions. | `bool` | `true` | no |
| `include_global_service_events` | Record global service events such as IAM. | `bool` | `true` | no |
| `enable_log_file_validation` | Create digest files so log tampering can be detected. | `bool` | `true` | no |

## Outputs

| Name | Description |
|---|---|
| `trail_arn` | ARN of the trail. |
| `trail_name` | Name of the trail. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Create the bucket with the `s3` module (`create_bucket_policy = false`). The policy built here extends the bucket's TLS-only policy.
