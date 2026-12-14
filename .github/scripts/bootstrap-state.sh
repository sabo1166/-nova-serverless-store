#!/usr/bin/env bash
# Keeps the bootstrap Terraform state alive between ephemeral CI runs WITHOUT configuring a
# Terraform backend (the bucket cannot be its own backend while it is being created).
#
#   restore : before plan/apply. First run (bucket absent) -> start with empty state.
#             Later runs -> download bootstrap/terraform.tfstate from the bucket.
#             Bucket exists but state object is missing (e.g. a past upload failed) ->
#             re-import the existing bucket settings so Terraform never tries to recreate them.
#   persist : after apply (even a failed one). Uploads terraform.tfstate back to the bucket
#             (SSE-S3, bucket is versioned so every previous state is kept).
#
# Required env: BUCKET, AWS_REGION. Run from the infra/bootstrap/ directory. Never prints credentials.
set -euo pipefail

STATE_KEY="bootstrap/terraform.tfstate"
action="${1:?usage: bootstrap-state.sh restore|persist}"
: "${BUCKET:?BUCKET is required}"

bucket_status() {
  # prints: exists | missing ; exits non-zero (with an error) if the bucket is not accessible.
  local out rc
  set +e
  out="$(aws s3api head-bucket --bucket "$BUCKET" 2>&1)"
  rc=$?
  set -e
  if [ "$rc" -eq 0 ]; then
    echo exists
  elif echo "$out" | grep -qE '\(404\)|Not Found|NoSuchBucket'; then
    echo missing
  else
    echo "::error::Bucket '$BUCKET' is not accessible (name taken by another AWS account, or missing s3 permissions)." >&2
    exit 1
  fi
}

case "$action" in
  restore)
    status="$(bucket_status)"
    if [ "$status" = "missing" ]; then
      echo "Bucket does not exist yet: first run, starting with empty state."
      exit 0
    fi

    if aws s3api head-object --bucket "$BUCKET" --key "$STATE_KEY" >/dev/null 2>&1; then
      aws s3 cp "s3://$BUCKET/$STATE_KEY" terraform.tfstate --only-show-errors
      echo "Restored bootstrap state from s3://$BUCKET/$STATE_KEY"
      exit 0
    fi

    echo "::warning::Bucket exists but no state object found. Importing existing bucket resources."
    terraform init -input=false
    imports=(
      "aws_s3_bucket.state"
      "aws_s3_bucket_public_access_block.state"
      "aws_s3_bucket_versioning.state"
      "aws_s3_bucket_server_side_encryption_configuration.state"
      "aws_s3_bucket_policy.state"
      "aws_s3_bucket_ownership_controls.state"
      "aws_s3_bucket_lifecycle_configuration.state"
    )
    for addr in "${imports[@]}"; do
      # Not-yet-existing sub-resources simply fail to import and are created by the plan.
      terraform import -input=false "$addr" "$BUCKET" >/dev/null 2>&1 \
        && echo "imported $addr" \
        || echo "::warning::could not import $addr (will be planned for creation)"
    done
    ;;

  persist)
    if [ ! -s terraform.tfstate ]; then
      echo "No local state to persist."
      exit 0
    fi
    if [ "$(bucket_status)" != "exists" ]; then
      echo "::error::State exists locally but the bucket was not created; cannot persist state." >&2
      exit 1
    fi
    aws s3 cp terraform.tfstate "s3://$BUCKET/$STATE_KEY" --sse AES256 --only-show-errors
    echo "Persisted bootstrap state to s3://$BUCKET/$STATE_KEY (versioned)."
    ;;

  *)
    echo "unknown action: $action" >&2
    exit 2
    ;;
esac
