#!/usr/bin/env bash
# Configuration consistency guards. Read-only: needs no AWS access and no credentials.
#
#   Region    backend.tf `region`, the `aws_region` default of the production root and the `aws_region`
#             default of the bootstrap stack must be identical. If AWS_REGION (the GitHub variable) is
#             set it must match too; with REQUIRE_AWS_REGION=1 an empty AWS_REGION is an error. The
#             workflows pass -backend-config="region=$AWS_REGION", which overrides the file, so without
#             this guard a wrong variable would silently win.
#   Lock key  every state key (production backend.tf, bootstrap-state.sh STATE_KEY) must have its
#             `<key>.tflock` listed in `lock_object_keys` of infra/bootstrap/main.tf. Otherwise the
#             lifecycle cleanup would silently stop covering the lock file after a key change.
#   Locking   backend.tf must keep `use_lockfile = true`.
#
# Usage: check-config-consistency.sh [repo-root]      (default: current directory)
set -euo pipefail

root="${1:-.}"
backend="$root/infra/environments/production/backend.tf"
prod_vars="$root/infra/environments/production/variables.tf"
boot_tf="$root/infra/bootstrap/main.tf"
boot_sh="$root/.github/scripts/bootstrap-state.sh"

failed=0
fail() { echo "::error::$*"; failed=1; }

for f in "$backend" "$prod_vars" "$boot_tf" "$boot_sh"; do
  [ -f "$f" ] || { echo "::error::missing file: $f"; exit 1; }
done

# Value of `<attr> = "<value>"` in a file; comment lines never match.
quoted_attr() { sed -n "s/^[[:space:]]*$2[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$1" | head -n1; }

# Default value of `variable "aws_region"`.
region_default() {
  awk '/^variable "aws_region"/{f=1} f&&/^}/{f=0} f' "$1" |
    sed -n 's/^[[:space:]]*default[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1
}

# ---- Region ----
backend_region="$(quoted_attr "$backend" region)"
prod_region="$(region_default "$prod_vars")"
boot_region="$(region_default "$boot_tf")"

[ -n "$backend_region" ] || fail "backend.tf declares no region"
[ -n "$prod_region" ] || fail "production variable aws_region has no default"
[ -n "$boot_region" ] || fail "bootstrap variable aws_region has no default"

if [ -n "$backend_region" ] && [ -n "$prod_region" ] && [ "$backend_region" != "$prod_region" ]; then
  fail "backend.tf region ('$backend_region') differs from the production aws_region default ('$prod_region')"
fi
if [ -n "$backend_region" ] && [ -n "$boot_region" ] && [ "$backend_region" != "$boot_region" ]; then
  fail "backend.tf region ('$backend_region') differs from the bootstrap aws_region default ('$boot_region')"
fi

if [ -n "${AWS_REGION:-}" ]; then
  if [ -n "$backend_region" ] && [ "$AWS_REGION" != "$backend_region" ]; then
    fail "GitHub variable AWS_REGION ('$AWS_REGION') differs from the backend.tf region ('$backend_region')"
  fi
elif [ "${REQUIRE_AWS_REGION:-0}" = "1" ]; then
  fail "GitHub variable AWS_REGION is not set"
fi

# ---- Lock keys ----
check_lock() {
  # $1 label, $2 state key
  if [ -z "$2" ]; then
    fail "$1: could not read the state key"
    return
  fi
  grep -qF "\"$2.tflock\"" "$boot_tf" ||
    fail "$1 state key '$2' has no lifecycle rule for its lock file: add \"$2.tflock\" to lock_object_keys in infra/bootstrap/main.tf"
}

check_lock "production" "$(quoted_attr "$backend" key)"
check_lock "bootstrap" "$(sed -n 's/^STATE_KEY="\([^"]*\)".*/\1/p' "$boot_sh" | head -n1)"

# ---- Native S3 locking ----
grep -Eq '^[[:space:]]*use_lockfile[[:space:]]*=[[:space:]]*true([[:space:]]|$)' "$backend" ||
  fail "backend.tf must keep use_lockfile = true"

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "Configuration consistency OK: region=$backend_region, lock files covered by lifecycle rules, use_lockfile=true"
