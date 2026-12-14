# Cognito user pool module

Creates a user pool (email sign-in, verified email, 12+ character passwords) and a public web app client that uses SRP only.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "cognito" {
  source = "../../modules/cognito"

  name_prefix = var.project
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name_prefix` | Prefix for resource names: the pool is `<name_prefix>-users`, the app client `<name_prefix>-web`. | `string` | - | **yes** |
| `password_minimum_length` | Minimum password length. | `number` | `12` | no |
| `access_token_validity_minutes` | Access token lifetime in minutes. | `number` | `60` | no |
| `id_token_validity_minutes` | ID token lifetime in minutes. | `number` | `60` | no |
| `refresh_token_validity_days` | Refresh token lifetime in days. | `number` | `30` | no |

## Outputs

| Name | Description |
|---|---|
| `user_pool_id` | Cognito user pool ID. |
| `user_pool_arn` | Cognito user pool ARN. |
| `client_id` | App client ID of the web client (the JWT audience). |
| `issuer_url` | Token issuer URL, for JWT authorizers. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- The app client has no secret and does not allow plain password auth flows. `issuer_url` and `client_id` feed the API Gateway JWT authorizer.
