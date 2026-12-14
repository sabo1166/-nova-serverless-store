# Remote state in the S3 bucket created by infra/bootstrap, with native S3 locking.
#
# `bucket` is deliberately not written here: the bucket name is configurable (GitHub variable
# TF_STATE_BUCKET) and a backend block cannot use variables. Pass it at init time:
#   terraform init -backend-config="bucket=<TF_STATE_BUCKET>"
# or: terraform init -backend-config=backend.hcl   (see backend.hcl.example)
#
# `region` is the approved region. The workflows also pass -backend-config="region=<AWS_REGION>";
# a command-line value overrides this file, so .github/scripts/check-config-consistency.sh fails the
# pipeline if the two ever differ.
#
# The lock file is stored next to the state as `<key>.tflock`. Its old versions are cleaned up by the
# lifecycle rules in infra/bootstrap/main.tf (variable lock_object_keys); the same script fails if
# `key` is changed here without updating that list.
terraform {
  backend "s3" {
    key          = "nova-store/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
