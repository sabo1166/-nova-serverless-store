# Offline test (mock AWS provider: no credentials, nothing is created).
#   terraform init -backend=false && terraform test
# Guards the rule that Terraform state must never be expired, and that the bucket baseline holds.
#
# Note: with Terraform 1.16.2, a FAILING assertion that reads the lifecycle rule list makes the CLI print a
# Go panic instead of the error_message (a Terraform bug in its failure printer). The exit code is still
# non-zero, so the check fails closed; the failing run name is printed before the stack trace.

mock_provider "aws" {}

variables {
  state_bucket_name = "nova-serverless-store-terraform-state-2026"
  aws_region        = "us-east-1"
}

run "state_objects_are_never_expired" {
  command = plan

  # No rule may apply to the whole bucket: every rule has a non-empty prefix filter.
  assert {
    condition     = alltrue([for r in aws_s3_bucket_lifecycle_configuration.state.rule : length(r.filter) == 1 && one(r.filter).prefix != null && one(r.filter).prefix != ""])
    error_message = "A lifecycle rule has an empty or missing prefix filter (it would apply to the whole bucket)."
  }

  # The only prefixes are plans/ and the exact lock keys.
  assert {
    condition = toset([for r in aws_s3_bucket_lifecycle_configuration.state.rule : one(r.filter).prefix]) == toset([
      "plans/",
      "nova-store/terraform.tfstate.tflock",
      "bootstrap/terraform.tfstate.tflock",
    ])
    error_message = "Unexpected lifecycle prefixes."
  }

  # No rule prefix may match a state object key.
  assert {
    condition = alltrue([
      for r in aws_s3_bucket_lifecycle_configuration.state.rule : alltrue([
        for state_key in ["nova-store/terraform.tfstate", "bootstrap/terraform.tfstate"] : !startswith(state_key, one(r.filter).prefix)
      ])
    ])
    error_message = "A lifecycle rule prefix matches a Terraform state object."
  }

  # Only the plans/ rule may expire current versions. Every other rule (the lock-file rules) may only
  # remove orphaned delete markers: S3 rejects expired_object_delete_marker combined with days/date,
  # so a rule configured that way cannot expire any current version.
  # (The previous form read expiration.days on the lock rules; AWS computes that attribute, so it is
  # unknown at plan time and the assertion could never be evaluated.)
  assert {
    condition = alltrue([
      for r in aws_s3_bucket_lifecycle_configuration.state.rule :
      one(r.filter).prefix == "plans/"
      ? one(r.expiration).days == 7
      : (length(r.expiration) == 1 && one(r.expiration).expired_object_delete_marker == true)
    ])
    error_message = "A rule other than plans/ may expire current versions, or the plans/ rule changed."
  }

  # Lock rules only delete noncurrent versions / orphaned delete markers.
  assert {
    condition = alltrue([
      for r in aws_s3_bucket_lifecycle_configuration.state.rule :
      one(r.filter).prefix == "plans/" || (
        length(r.noncurrent_version_expiration) == 1 &&
        alltrue([for e in r.expiration : e.expired_object_delete_marker == true])
      )
    ])
    error_message = "A lock cleanup rule has the wrong shape."
  }

  assert {
    condition     = alltrue([for r in aws_s3_bucket_lifecycle_configuration.state.rule : alltrue([for n in r.noncurrent_version_expiration : n.noncurrent_days >= 1])])
    error_message = "noncurrent_days must be >= 1."
  }

  # Added assertions (they only make the guard stricter; none of the assertions above was removed).
  # Exactly the three expected rules exist.
  assert {
    condition     = length(aws_s3_bucket_lifecycle_configuration.state.rule) == 3
    error_message = "Unexpected number of lifecycle rules (expected plans/ plus the two lock keys)."
  }

  # Noncurrent-version retention is exactly 1 day for plans/ and var.lock_noncurrent_version_days for lock keys.
  assert {
    condition = alltrue([
      for r in aws_s3_bucket_lifecycle_configuration.state.rule :
      one(r.noncurrent_version_expiration).noncurrent_days == (one(r.filter).prefix == "plans/" ? 1 : var.lock_noncurrent_version_days)
    ])
    error_message = "Unexpected noncurrent_days."
  }

  assert {
    condition     = alltrue([for r in aws_s3_bucket_lifecycle_configuration.state.rule : r.status == "Enabled"])
    error_message = "All lifecycle rules must be Enabled."
  }
}

run "bucket_baseline" {
  command = plan

  assert {
    condition     = aws_s3_bucket.state.bucket == "nova-serverless-store-terraform-state-2026" && aws_s3_bucket.state.force_destroy == false
    error_message = "Bucket name or force_destroy."
  }

  assert {
    condition     = aws_s3_bucket_versioning.state.versioning_configuration[0].status == "Enabled"
    error_message = "Versioning must be Enabled."
  }

  assert {
    condition     = one([for r in aws_s3_bucket_server_side_encryption_configuration.state.rule : one(r.apply_server_side_encryption_by_default).sse_algorithm]) == "AES256"
    error_message = "SSE-S3 (AES256) required."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.state.block_public_acls,
      aws_s3_bucket_public_access_block.state.block_public_policy,
      aws_s3_bucket_public_access_block.state.ignore_public_acls,
      aws_s3_bucket_public_access_block.state.restrict_public_buckets,
    ])
    error_message = "All four Block Public Access settings required."
  }

  assert {
    condition     = one([for r in aws_s3_bucket_ownership_controls.state.rule : r.object_ownership]) == "BucketOwnerEnforced"
    error_message = "Ownership controls must be BucketOwnerEnforced."
  }
}

run "rejects_lock_key_that_could_match_state" {
  command = plan

  variables {
    lock_object_keys = {
      production = "nova-store/terraform.tfstate"
    }
  }

  expect_failures = [var.lock_object_keys]
}

run "rejects_lock_key_without_tflock_suffix" {
  command = plan

  variables {
    lock_object_keys = {
      production = "nova-store/terraform.tfstate.bak"
    }
  }

  expect_failures = [var.lock_object_keys]
}

run "rejects_invalid_bucket_name" {
  command = plan

  variables {
    state_bucket_name = "Bad_Name"
  }

  expect_failures = [var.state_bucket_name]
}
