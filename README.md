# Nova Store – AWS Serverless E-Commerce

Terraform + Python (Lambda) + React, deployed by GitHub Actions. Architecture:
CloudFront + WAF → S3 (React) → API Gateway (Cognito JWT) → Lambdas (products, cart, orders) → DynamoDB;
orders → SQS → order-processor Lambda → EventBridge. CloudWatch, CloudTrail and IAM for monitoring/security.

```
infra/
  bootstrap/               Creates ONLY the remote-state S3 bucket (local state, no backend)
  modules/                 13 reusable modules, each with README.md (inputs/outputs documented)
    dynamodb iam lambda cognito api-gateway sqs eventbridge s3 cloudfront waf monitoring sns cloudtrail
  environments/production/ Composition of the modules: main.tf, providers.tf, backend.tf,
                           variables.tf, outputs.tf, terraform.tfvars.example, tests/
backend/      Python Lambdas (+ common/ helpers bundled into each) and tests/
frontend/     React (Vite) storefront
.github/
  workflows/  bootstrap-s3.yml (4 jobs), deploy.yml (4 jobs), ci.yml (pull-request checks, never deploys)
  scripts/    bootstrap-state.sh (persists bootstrap state in the bucket)
              check-config-consistency.sh (region / lock-key guards, read-only)
.terraform-version   Terraform version used locally and in CI (1.16.2)
```

### Terraform module graph (no cycles)

```
dynamodb, sqs, eventbridge, cognito, sns, waf, s3 (x2)      no dependencies on other modules
iam         <- dynamodb, sqs, eventbridge
lambda      <- iam, dynamodb, sqs, eventbridge
cloudfront  <- waf, s3 (frontend bucket)        also owns the bucket policy (needs the distribution ARN)
api-gateway <- lambda, cognito, cloudfront
monitoring  <- sns, lambda, sqs, api-gateway
cloudtrail  <- s3 (trail bucket)                also owns the bucket policy (needs CloudTrail statements)
```

Resources get consistent names (`<project>-<thing>`) and, through the provider's `default_tags`, the tags
`Project`, `Environment` and `ManagedBy`.

## Requirements and approved settings

| Item | Value |
|---|---|
| Terraform (local and CI) | **1.16.2**, pinned in every workflow and in `.terraform-version`; every Terraform directory requires `>= 1.11.0` (S3 native locking is stable from 1.11) |
| AWS provider | `~> 5.80` |
| Region | `us-east-1` — `backend.tf`, the `aws_region` defaults of the production root and the bootstrap, and the GitHub variable `AWS_REGION` |
| State bucket | `nova-serverless-store-terraform-state-2026`, supplied **only** through the GitHub variable `TF_STATE_BUCKET` (never written in code) |
| Remote state | S3 backend, key `nova-store/terraform.tfstate`, native locking `use_lockfile = true` (`infra/environments/production/backend.tf`) |

The backend `bucket` is passed at init time (`-backend-config="bucket=..."`, or `backend.hcl`, see `backend.hcl.example`).
The workflows also pass the region; a command-line value overrides the file, so
`.github/scripts/check-config-consistency.sh` runs in CI and in both deployment workflows and **fails** if
the region differs between `backend.tf`, the two `aws_region` defaults and `vars.AWS_REGION`, if a state key has no
lifecycle rule for its `.tflock` file, or if `use_lockfile = true` is removed.

## GitHub configuration

| Kind | Name | Value |
|---|---|---|
| Secret | `AWS_ACCESS_KEY_ID` | Access key of an IAM user dedicated to this project |
| Secret | `AWS_SECRET_ACCESS_KEY` | Its secret key |
| Variable | `AWS_REGION` | `us-east-1` |
| Variable | `TF_STATE_BUCKET` | `nova-serverless-store-terraform-state-2026` |
| Environment | `production` | Add **Required reviewers**: both `bootstrap-apply` and `deploy` wait for approval |

Secrets are never printed, committed or written to artifacts. Terraform state and plans are never uploaded as GitHub artifacts.

## Step 1 – Bootstrap the state bucket (once)

Run **Actions → Bootstrap S3 state bucket → Run workflow**. Jobs, in order, each `needs` the previous one:

1. `validate` – configuration guards (region, lock keys), `terraform fmt`/`validate`, offline `terraform test` (lifecycle safety), script syntax
2. `security-check` – Trivy (Terraform misconfiguration) + Gitleaks (secrets)
3. `bootstrap-plan` – plan only; the plan is shown in the run summary. Fails if it would delete anything
4. `bootstrap-apply` – waits for approval in `production`, applies, persists state, verifies bucket settings

The application stack is **not** deployed by this workflow.

### How bootstrap state is preserved

The bootstrap Terraform has no backend (the bucket cannot be its own backend while being created) and CI runners are
discarded after each run. So `.github/scripts/bootstrap-state.sh`:

- **after apply** (even a failed one) copies `terraform.tfstate` to `s3://<bucket>/bootstrap/terraform.tfstate`
  (private, SSE-S3, versioned, TLS-only, never expired by lifecycle rules);
- **before plan/apply** restores it; on the very first run (no bucket yet) it starts empty;
- if the bucket exists but the state object is missing, it re-imports the existing bucket settings so Terraform never tries to recreate them;
- if the bucket name belongs to someone else it stops with an error.

The bucket has `prevent_destroy` and `force_destroy = false`. The apply job re-plans and refuses to run unless the plan hash
equals the one that was reviewed.

### State bucket lifecycle rules

Defined in `infra/bootstrap/main.tf`. **Every rule is scoped by a key prefix; no rule applies to the whole bucket.**

| Objects | Rule |
|---|---|
| `nova-store/terraform.tfstate`, `bootstrap/terraform.tfstate` (the Terraform state) | **No rule.** The current version and every noncurrent version are kept. |
| `plans/*` (saved plan bundles of the deploy workflow) | Current version expires after 7 days, noncurrent versions after 1 day, incomplete multipart uploads are aborted after 7 days. |
| `nova-store/terraform.tfstate.tflock`, `bootstrap/terraform.tfstate.tflock` (exact lock-file keys, variable `lock_object_keys`) | Noncurrent versions are deleted after 7 days (`lock_noncurrent_version_days`); an orphaned delete marker is removed once no versions remain. The current version is never expired. |

- Terraform writes its lock file next to the state as `<state key>.tflock`. Every lock key must end in `.tflock`
  (enforced by a variable validation), and no state key contains that text, so a lock-file prefix can never match a
  state object. The bootstrap has no backend and therefore creates no lock file today; its key is listed only so one
  would be covered if a backend were ever added.
- **Deliberate decision — no bucket-wide multipart cleanup.** An earlier version had a rule with an empty filter that
  aborted incomplete multipart uploads for the whole bucket. It was removed because no rule may apply to the whole
  bucket; the abort setting now exists only inside the `plans/` rule. Incomplete multipart uploads under `bootstrap/`
  and `nova-store/` are therefore not cleaned up automatically (state and lock files are tiny and written in a single
  part, so this is expected to have no practical effect).
- `infra/bootstrap/tests/lifecycle.tftest.hcl` (offline, mock provider) asserts all of the above. It was checked against
  12 deliberately unsafe variants of the configuration (whole-bucket rule, rule on a state prefix, rule on the exact
  state key, lock rule expiring current versions, bad lock keys, changed retention, disabled rule, dropped rule), and
  all 12 are blocked. With Terraform 1.16.2 a failing assertion on the rule list prints a Go panic instead of the
  message (a Terraform bug in its failure printer); the exit code is still non-zero.
- Not yet confirmed against a real bucket (nothing has been applied).

## Step 2 – Deploy the application

Run **Actions → Deploy → Run workflow** (manual only; add a `push` trigger later if you want deploy-on-merge):

1. `validate` – configuration guards (region, lock keys), fmt/validate for the root and every module, offline `terraform test`, Python `compileall`, frontend build
2. `test-security` – Lambda tests, `pip-audit`, `npm audit`, Trivy, Gitleaks
3. `terraform-plan` – init with the S3 backend, plan, refuses destructive plans, stores the plan bundle in `s3://<bucket>/plans/` (not as an artifact)
4. `deploy` – waits for approval in `production`, verifies the plan checksum, applies **that** plan, builds and publishes the frontend, invalidates CloudFront, verifies the site and API

Nothing is ever destroyed automatically. Destroying must be a deliberate manual action.

## Local checks (no AWS needed)

Use Terraform 1.16.2 (see `.terraform-version`).

```powershell
terraform fmt -check -recursive
bash .github/scripts/check-config-consistency.sh      # region / lock-key guards (Git Bash or WSL)
cd infra/environments/production; terraform init -backend=false; terraform validate; terraform test   # mock provider, offline
cd ../../bootstrap; terraform init -backend=false; terraform validate; terraform test                 # lifecycle safety tests, offline
# each module:  cd infra/modules/<name>; terraform init -backend=false; terraform validate
cd ../../backend; pip install -r requirements-dev.txt; python -m pytest tests
cd ../frontend; npm ci; npm run build; npm audit --audit-level=high
```

`ci.yml` runs the Terraform, guard and test steps above on every pull request. It never plans or applies anything.

## Notes

- Products are public (`GET /products`); cart and orders require a Cognito login. Order prices are read server-side.
- Order flow: `POST /orders` → `PENDING` → SQS → processor sets `CONFIRMED` and emits `OrderConfirmed` on `NOVA-Order-Events`.
  Failures retry 3× then go to the DLQ (alarmed).
- The diagram's `nova-order-processer` is spelled `nova-order-processor` here.
- Set `alarm_email` (Terraform variable) to receive alarm emails.
- Billable resources: WAF, CloudTrail, CloudWatch alarms/logs, DynamoDB point-in-time recovery; the rest is pay-per-use.
- The IAM user needs permissions for everything in `infra/`; start broad on a throwaway account, then tighten. Prefer OIDC over long-lived keys later.
