# Bootstrap: creates ONLY the S3 bucket that stores the main stack's Terraform state
# (and the reviewed plan files of the deploy workflow). No application resources here.
#
# State handling of THIS configuration:
#   - There is deliberately NO `backend` block: a bucket cannot safely store the state of
#     the Terraform run that creates it (chicken-and-egg), so this stays on local state.
#   - Because CI runners are ephemeral, the bootstrap-s3 workflow copies terraform.tfstate to
#     s3://<bucket>/bootstrap/terraform.tfstate (private, SSE-S3, versioned) after every apply
#     and restores it before every plan. See .github/scripts/ and README.md.
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

variable "aws_region" {
  description = "Region for the state bucket."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique name of the Terraform state bucket."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "state_bucket_name must be a valid S3 bucket name (3-63 chars, lowercase letters, digits, dots, hyphens)."
  }
}

variable "lock_object_keys" {
  description = <<-EOT
    Exact S3 object keys of Terraform native lock files (`use_lockfile = true`). Terraform stores the lock
    next to the state as `<state key>.tflock`. Lifecycle cleanup is applied to these keys only.
    production: backend.tf key `nova-store/terraform.tfstate`. bootstrap: the bootstrap state is a plain
    object with no backend, so no lock exists today; the key is listed so one would be covered if added.
  EOT
  type        = map(string)
  default = {
    production = "nova-store/terraform.tfstate.tflock"
    bootstrap  = "bootstrap/terraform.tfstate.tflock"
  }

  validation {
    condition     = alltrue([for key in values(var.lock_object_keys) : endswith(key, ".tflock") && !startswith(key, "/")])
    error_message = "Every lock object key must end in .tflock (so it can never match a state object) and must not start with '/'."
  }
}

variable "lock_noncurrent_version_days" {
  description = "Days after which noncurrent versions of lock objects are deleted."
  type        = number
  default     = 7

  validation {
    condition     = var.lock_noncurrent_version_days >= 1
    error_message = "lock_noncurrent_version_days must be at least 1."
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "nova"
      Purpose   = "terraform-state"
      ManagedBy = "terraform-bootstrap"
    }
  }
}

resource "aws_s3_bucket" "state" {
  bucket = var.state_bucket_name

  # Never let Terraform delete the bucket that holds state.
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

# Disables ACLs entirely: the bucket owner owns every object.
resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# SSE-S3 (AES-256).
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Lifecycle behaviour. EVERY rule below is scoped by a key prefix; there is deliberately no
# rule for the whole bucket, so nothing can ever match the Terraform state objects.
#
#   Object                                    Rule
#   ----------------------------------------  --------------------------------------------------
#   plans/*  (saved plan bundles)             current version expires after 7 days, noncurrent
#                                             versions after 1 day, unfinished uploads aborted
#   <exact lock key>  (*.tflock, see          noncurrent versions deleted after
#   var.lock_object_keys)                     var.lock_noncurrent_version_days (7); an orphaned
#                                             delete marker is removed once no versions remain.
#                                             The CURRENT version is never expired.
#   nova-store/terraform.tfstate              NO rule: current and all old versions are kept
#   bootstrap/terraform.tfstate               NO rule: current and all old versions are kept
#
# Deliberate decision: there is NO bucket-wide rule that aborts incomplete multipart uploads (an
# earlier version had one with an empty filter). No rule may apply to the whole bucket, so the
# abort_incomplete_multipart_upload setting exists only inside the plans/ rule. Incomplete multipart
# uploads under bootstrap/ and nova-store/ are therefore not cleaned up automatically; state and lock
# files are tiny and written with single-part uploads, so this is expected to have no practical effect.
#
# A lock key is the state key plus ".tflock", so its prefix cannot match the state key (the state
# key is shorter and does not start with it), and the validation on var.lock_object_keys rejects
# any key that does not end in ".tflock".
resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    id     = "expire-saved-plans"
    status = "Enabled"

    filter {
      prefix = "plans/"
    }

    expiration {
      days = 7
    }

    noncurrent_version_expiration {
      noncurrent_days = 1
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  dynamic "rule" {
    for_each = var.lock_object_keys

    content {
      id     = "cleanup-lock-${rule.key}"
      status = "Enabled"

      # Exact object key used as the prefix: matches only that lock object.
      filter {
        prefix = rule.value
      }

      noncurrent_version_expiration {
        noncurrent_days = var.lock_noncurrent_version_days
      }

      # Removes the delete marker left after an unlock, only when no older versions remain.
      expiration {
        expired_object_delete_marker = true
      }
    }
  }

  depends_on = [aws_s3_bucket_versioning.state]
}

data "aws_iam_policy_document" "state" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  statement {
    sid       = "DenyOldTlsVersions"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.state.arn, "${aws_s3_bucket.state.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "NumericLessThan"
      variable = "s3:TlsVersion"
      values   = ["1.2"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket = aws_s3_bucket.state.id
  policy = data.aws_iam_policy_document.state.json

  depends_on = [aws_s3_bucket_public_access_block.state]
}

output "state_bucket_name" {
  description = "Use this as the TF_STATE_BUCKET GitHub variable."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_region" {
  description = "Region of the state bucket (use as the AWS_REGION GitHub variable)."
  value       = var.aws_region
}
