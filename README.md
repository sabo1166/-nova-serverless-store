<h1 align="center">🛒 Nova Store — AWS Serverless E-Commerce Platform</h1>

<p align="center">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=24&pause=1000&color=2496ED&center=true&vCenter=true&width=850&lines=AWS+Serverless+E-Commerce+Platform;Infrastructure+as+Code+with+Terraform;Python+Lambda+%2B+React+%2B+DynamoDB;Secure+CI%2FCD+with+GitHub+Actions" alt="Animated Project Title" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/AWS-Serverless-FF9900?logo=amazonaws&logoColor=white" />
  <img src="https://img.shields.io/badge/Terraform-1.16.2-7B42BC?logo=terraform&logoColor=white" />
  <img src="https://img.shields.io/badge/Python-Lambda-3776AB?logo=python&logoColor=white" />
  <img src="https://img.shields.io/badge/React-Vite-61DAFB?logo=react&logoColor=black" />
  <img src="https://img.shields.io/badge/GitHub_Actions-CI%2FCD-2088FF?logo=githubactions&logoColor=white" />
</p>

---

## 🏗️ Architecture

<p align="center">
  <img src="https://github.com/sabo1166/-nova-serverless-store/blob/main/docs/architecture%20(1).gif?raw=true" alt="Nova Store serverless architecture: CloudFront + WAF, S3 React frontend, API Gateway with Cognito JWT, Lambda functions, DynamoDB, SQS order queue with DLQ, order-processor Lambda, EventBridge, CloudWatch, SNS, CloudTrail, and GitHub Actions with Terraform remote state" width="100%" />
</p>

<p align="center"><a href="https://github.com/sabo1166/-nova-serverless-store/blob/main/docs/architecture%20(1).gif?raw=true">Open full-size GIF</a></p>

The diagram shows what the Terraform in this repository defines. **Nothing has been applied to AWS yet**; GitHub Actions authenticates with IAM user access keys (OIDC is planned).

### 🎨 Architecture Legend

| Marker | Meaning |
|---|---|
| ⚪ White flow | Customer → WAF → CloudFront → S3 (React) and Browser → API Gateway |
| 🟠 Orange flow | API Gateway → Lambda functions → DynamoDB |
| 🟣 Purple flow | Asynchronous order pipeline: `orders` Lambda → SQS → `order-processor` → EventBridge |
| 🟢 Green flow | Developer → GitHub Actions → AWS (IAM access key) → Terraform remote state |
| 🔴 Red dashed | Authentication (Cognito JWT) and failed messages to the Dead-Letter Queue |
| 🔵 Cyan dotted | Monitoring: CloudWatch logs & alarms → SNS email; CloudTrail audit |

### Key Architecture Features

- Fully serverless, pay-per-use compute and data layer.
- Edge protection with **AWS WAF** in front of **CloudFront**.
- Private S3 frontend bucket served only through CloudFront.
- **Cognito JWT authorizer** on API Gateway (products public, cart & orders protected).
- Event-driven order processing with **SQS**, retries, and a **DLQ** (alarmed).
- Order events published to **EventBridge** (`NOVA-Order-Events`).
- **13 reusable Terraform modules**, each documented with inputs/outputs.
- Remote Terraform state in S3 with **native locking** (`use_lockfile = true`).

---

## 📌 Project Overview

This project demonstrates the design and implementation of a **serverless e-commerce platform on AWS** using Terraform, Python Lambda functions, a React storefront, and GitHub Actions.

The infrastructure follows a **modular Infrastructure as Code** approach, with a focus on serverless architecture, API security, event-driven processing, observability, safe remote state management, and guarded deployment workflows.

The project provides a practical environment for learning AWS serverless and DevOps engineering concepts.

---

## 🛠️ Tools & Technologies

| Category | Technology | Purpose |
|---|---|---|
| Cloud Provider | AWS | Cloud infrastructure |
| Infrastructure as Code | Terraform 1.16.2 | Provisioning and managing infrastructure |
| Compute | AWS Lambda (Python) | Products, cart, orders, order-processor |
| API | Amazon API Gateway | REST API with JWT authorizer |
| Authentication | Amazon Cognito | User pool and JWT tokens |
| Database | Amazon DynamoDB | Products, carts, orders tables |
| Messaging | Amazon SQS | Order queue + Dead-Letter Queue |
| Events | Amazon EventBridge | `OrderConfirmed` events |
| Frontend Hosting | Amazon S3 + CloudFront | React (Vite) storefront delivery |
| Edge Security | AWS WAF | Web ACL in front of CloudFront |
| Monitoring | Amazon CloudWatch + SNS | Logs, alarms and email notifications |
| Auditing | AWS CloudTrail | API activity audit trail |
| CI/CD | GitHub Actions | CI, bootstrap and deploy workflows |
| Security Scanning | Trivy, Gitleaks, pip-audit, npm audit | IaC, secrets and dependency checks |
| Remote State | Amazon S3 | Terraform state with native lockfile |
| Version Control | Git & GitHub | Source code management |

---

## ⚙️ Infrastructure Components

**1. Edge & Frontend — CloudFront, WAF, S3**
- CloudFront distribution over HTTPS.
- AWS WAF Web ACL attached to the distribution.
- Private S3 bucket for the React build (bucket policy owned by the CloudFront module).
- Cache invalidation after each frontend deploy.

**2. API & Authentication — API Gateway, Cognito**
- `GET /products` is public.
- Cart and order routes require a Cognito login (JWT authorizer).
- Order prices are read **server-side**, never trusted from the client.

**3. Compute — AWS Lambda (Python)**
- `products`, `cart`, `orders` and `order-processor` functions.
- Shared `common/` helpers bundled into each function.
- Least-privilege IAM roles per function.

**4. Data — Amazon DynamoDB**
- Products, carts and orders tables.
- Point-in-time recovery enabled.

**5. Async Order Pipeline — SQS & EventBridge**
- `POST /orders` → order saved as `PENDING` → message to SQS.
- `order-processor` sets `CONFIRMED` and emits `OrderConfirmed` on `NOVA-Order-Events`.
- Failures retry **3×**, then move to the DLQ (CloudWatch alarm).

**6. Observability & Audit — CloudWatch, SNS, CloudTrail**
- Lambda logs and alarms (DLQ depth, API errors).
- Alarm notifications by email (`alarm_email` variable).
- CloudTrail trail with its own S3 bucket and bucket policy.

**7. Terraform Remote State**
- S3 backend, key `nova-store/terraform.tfstate`.
- Native S3 locking (`use_lockfile = true`).
- Versioning, SSE, TLS-only access, `prevent_destroy`.
- Prefix-scoped lifecycle rules — **no rule ever applies to the whole bucket or to state files**.

---

## 🧩 Terraform Module Graph (no cycles)

```
dynamodb, sqs, eventbridge, cognito, sns, waf, s3 (x2)   → no dependencies
iam          ← dynamodb, sqs, eventbridge
lambda       ← iam, dynamodb, sqs, eventbridge
cloudfront   ← waf, s3 (frontend bucket)
api-gateway  ← lambda, cognito, cloudfront
monitoring   ← sns, lambda, sqs, api-gateway
cloudtrail   ← s3 (trail bucket)
```

All resources follow the naming pattern `<project>-<thing>` and receive the default tags `Project`, `Environment` and `ManagedBy`.

---

## 🔄 Implementation Steps

**Step 1 — Project Structure**
Created a modular layout: `infra/` (bootstrap, 13 modules, production environment), `backend/`, `frontend/`, `.github/`.

**Step 2 — Remote State Bootstrap**
Wrote a dedicated bootstrap configuration for the state bucket, with a script that persists its own state inside the bucket.

**Step 3 — Data & Messaging**
Defined DynamoDB tables, the SQS queue with DLQ, and the EventBridge bus.

**Step 4 — Compute & IAM**
Built the Python Lambda functions and scoped IAM roles for each.

**Step 5 — API & Authentication**
Configured API Gateway routes with a Cognito JWT authorizer.

**Step 6 — Frontend Delivery**
Set up the private S3 bucket, CloudFront distribution and WAF.

**Step 7 — Observability & Audit**
Added CloudWatch alarms, SNS notifications and CloudTrail.

**Step 8 — GitHub Actions CI/CD**
Created three workflows: pull-request CI, state bootstrap, and application deploy.

**Step 9 — Testing & Guards**
Added offline `terraform test` suites, Lambda unit tests and configuration consistency checks.

---

## 🔁 CI/CD Workflows

The repository contains three GitHub Actions workflows.

### Pull Request CI (`ci.yml`)
Runs formatting, validation, guards and tests on every pull request. **It never plans or applies.**

### Bootstrap S3 State Bucket (`bootstrap-s3.yml`) — manual, run once

```
Workflow Dispatch (manual)
        |
        v
Validate  (region / lock-key guards, fmt, validate, offline tests)
        |
        v
Security Check  (Trivy + Gitleaks)
        |
        v
Bootstrap Plan  (fails if anything would be deleted)
        |
        v
Production Environment Approval
        |
        v
Bootstrap Apply  (plan hash must match the reviewed plan)
        |
        v
Persist State + Verify Bucket Settings
```

### Deploy Application (`deploy.yml`) — manual

```
Workflow Dispatch (manual)
        |
        v
Validate  (guards, fmt/validate root + modules, terraform test, Python compileall, frontend build)
        |
        v
Test & Security  (pytest, pip-audit, npm audit, Trivy, Gitleaks)
        |
        v
Terraform Plan  (refuses destructive plans; bundle stored in s3://<bucket>/plans/)
        |
        v
Production Environment Approval
        |
        v
Apply Verified Plan  (checksum checked)
        |
        v
Build & Publish Frontend → Invalidate CloudFront
        |
        v
Verify Site and API
```

> Nothing is ever destroyed automatically. Terraform state and plans are **never** uploaded as GitHub artifacts.

---

## 📁 Project Structure

```
nova-serverless-store/
│
├── .github/
│   ├── workflows/
│   │   ├── ci.yml
│   │   ├── bootstrap-s3.yml
│   │   └── deploy.yml
│   └── scripts/
│       ├── bootstrap-state.sh
│       └── check-config-consistency.sh
│
├── docs/
│   └── architecture (1).gif    (animated architecture diagram)
│
├── infra/
│   ├── bootstrap/              (remote-state S3 bucket only, local state)
│   │   └── tests/lifecycle.tftest.hcl
│   ├── modules/                (13 modules, each with README.md)
│   │   ├── dynamodb/   ├── iam/          ├── lambda/
│   │   ├── cognito/    ├── api-gateway/  ├── sqs/
│   │   ├── eventbridge/├── s3/           ├── cloudfront/
│   │   ├── waf/        ├── monitoring/   ├── sns/
│   │   └── cloudtrail/
│   └── environments/
│       └── production/
│           ├── main.tf
│           ├── providers.tf
│           ├── backend.tf
│           ├── variables.tf
│           ├── outputs.tf
│           ├── terraform.tfvars.example
│           └── tests/
│
├── backend/                    (Python Lambdas + common/ helpers + tests/)
├── frontend/                   (React + Vite storefront)
├── .terraform-version          (1.16.2)
└── README.md
```

---

## 🚀 Deployment Guide

### Prerequisites

- AWS account and an IAM user dedicated to this project
- Terraform **1.16.2** (see `.terraform-version`)
- Python 3 and Node.js
- Git and a GitHub account

### 1. Clone the Repository

```bash
git clone https://github.com/sabo1166/-nova-serverless-store.git
cd -nova-serverless-store
```

### 2. Configure GitHub

| Kind | Name | Value |
|---|---|---|
| Secret | `AWS_ACCESS_KEY_ID` | Access key of the project IAM user |
| Secret | `AWS_SECRET_ACCESS_KEY` | Its secret key |
| Variable | `AWS_REGION` | `us-east-1` |
| Variable | `TF_STATE_BUCKET` | `nova-serverless-store-terraform-state-2026` |
| Environment | `production` | Add **Required reviewers** |

### 3. Bootstrap the State Bucket (once)

**Actions → Bootstrap S3 state bucket → Run workflow**, then approve the `production` environment.

### 4. Deploy the Application

**Actions → Deploy → Run workflow**, review the plan, then approve.

### Local Checks (no AWS needed)

```bash
terraform fmt -check -recursive
bash .github/scripts/check-config-consistency.sh

cd infra/environments/production
terraform init -backend=false && terraform validate && terraform test

cd ../../bootstrap
terraform init -backend=false && terraform validate && terraform test

cd ../../backend && pip install -r requirements-dev.txt && python -m pytest tests
cd ../frontend && npm ci && npm run build && npm audit --audit-level=high
```

---

## 🧪 Validation & Testing

| Check | Result |
|---|---|
| Terraform formatting | Runs in `ci.yml` |
| Terraform validation (root + 13 modules) | Runs in `ci.yml` |
| Offline `terraform test` (mock provider) | Runs in `ci.yml` |
| Lifecycle safety tests | 12 / 12 unsafe variants blocked |
| Region / lock-key consistency guards | Runs in `ci.yml` |
| Lambda unit tests | Runs in `ci.yml` |
| Frontend build | Runs in `ci.yml` |
| AWS deployment | Not yet verified |
| End-to-end order flow | Not yet verified |

> **Important:** Passing validation and offline tests confirms the configuration is structurally correct. It does not guarantee that AWS deployment or IAM permissions will work successfully.

---

## 🔐 Security Considerations

- WAF in front of CloudFront.
- Private S3 frontend bucket (CloudFront access only).
- Cognito JWT authorization for cart and orders.
- Server-side price lookup for orders.
- Least-privilege IAM roles per Lambda.
- Secrets never printed, committed or written to artifacts.
- Trivy, Gitleaks, pip-audit and npm audit in the pipeline.
- Destructive Terraform plans are refused automatically.
- Applied plan must match the reviewed plan (checksum).
- State bucket: versioning, encryption, TLS-only, `prevent_destroy`.
- CloudTrail auditing of AWS API activity.

**Current limitations:**
- GitHub Actions uses long-lived IAM user access keys; migrating to **OIDC** is planned.
- The production approval gate only works once the GitHub Environment has required reviewers.
- The CI IAM user needs broad permissions for everything in `infra/`; these should be tightened after the first deployment.

---

## 💰 Cost Considerations

Most services are pay-per-use, but some resources are billed even with no traffic:

- AWS WAF (Web ACL + rules)
- CloudTrail
- CloudWatch alarms and log storage
- DynamoDB point-in-time recovery
- S3 storage and CloudFront data transfer

Always review the AWS pricing calculator and the Terraform plan before deploying. Destroy lab resources when no longer needed.

---

## 🧹 Cleanup

Nothing is destroyed automatically. For Terraform-managed infrastructure:

```bash
terraform plan -destroy
```

Only after reviewing the destruction plan and explicitly deciding to proceed:

```bash
terraform destroy
```

> **Warning:** The state bucket has `prevent_destroy`. Remove the application stack first; never delete the state backend before the infrastructure that depends on it.

---

## 🎯 Learning Objectives

- Serverless architecture on AWS
- Infrastructure as Code with reusable Terraform modules
- API security with Cognito and API Gateway
- Event-driven design with SQS, DLQ and EventBridge
- Edge security with CloudFront and WAF
- Observability with CloudWatch, SNS and CloudTrail
- Safe Terraform remote state and locking
- Guarded CI/CD with GitHub Actions

---

## 📌 Project Status

**Experimental Learning Project**

The Terraform configuration and tests run offline with no AWS account needed. Actual AWS provisioning and the end-to-end order flow remain unverified.

---

## 👨‍💻 Author

**Mohammed Gamal Al Jaafari**

Cloud Engineering | AWS | Terraform | DevOps

GitHub: [sabo1166](https://github.com/sabo1166)

<p align="center"><b>Building, Learning, and Engineering on AWS ☁️</b></p>
