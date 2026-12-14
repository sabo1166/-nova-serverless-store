# DynamoDB tables module

Creates on-demand (PAY_PER_REQUEST) DynamoDB tables from a map, with encryption at rest and point-in-time recovery, plus optional seed items.

## Usage

From `infra/environments/production/main.tf`:

```hcl
module "dynamodb" {
  source = "../../modules/dynamodb"

  name_prefix = var.project

  tables = {
    products = { hash_key = "id" }
    cart     = { hash_key = "user_id", range_key = "product_id" }
    orders   = { hash_key = "user_id", range_key = "order_id" }
  }

  seed_items = {
    for id, product in local.seed_products : id => {
      table = "products"
      item = jsonencode({
        id          = { S = id }
        name        = { S = product.name }
        description = { S = product.description }
        price       = { N = product.price }
      })
    }
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name_prefix` | Prefix for table names. A table with key `products` is named `<name_prefix>-products`. | `string` | - | **yes** |
| `tables` | Tables to create, keyed by name suffix. Key attributes are always strings (type S). | `map(object)` | - | **yes** |
| `point_in_time_recovery` | Enable point-in-time recovery on every table. | `bool` | `true` | no |
| `seed_items` | Optional initial items, keyed by a unique id. `table` is a key of `tables`; `item` is the item in DynamoDB JSON (e.g. jsonencode({ id = { S = "p-1" } })). Terraform never overwrites an item after creation. | `map(object)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| `table_names` | Table names keyed by the keys of `tables`. |
| `table_arns` | Table ARNs keyed by the keys of `tables`. |

## Requirements

- Terraform `>= 1.11.0`
- Providers: `aws` `~> 5.80`

## Notes

- Table name is `<name_prefix>-<key>`; key attributes are always strings (type `S`).
- Seed items are created once and then ignored by Terraform (`ignore_changes = [item]`), so edits made through the console or API are never reverted.
