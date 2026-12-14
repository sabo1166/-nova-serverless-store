locals {
  # Attributes that must be declared: the hash key and, when present, the range key.
  key_attributes = {
    for key, table in var.tables :
    key => concat([table.hash_key], table.range_key == null ? [] : [table.range_key])
  }
}

resource "aws_dynamodb_table" "this" {
  for_each = var.tables

  name         = "${var.name_prefix}-${each.key}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = each.value.hash_key
  range_key    = each.value.range_key

  dynamic "attribute" {
    for_each = local.key_attributes[each.key]

    content {
      name = attribute.value
      type = "S"
    }
  }

  point_in_time_recovery {
    enabled = var.point_in_time_recovery
  }

  server_side_encryption {
    enabled = true
  }
}

resource "aws_dynamodb_table_item" "seed" {
  for_each = var.seed_items

  table_name = aws_dynamodb_table.this[each.value.table].name
  hash_key   = aws_dynamodb_table.this[each.value.table].hash_key
  item       = each.value.item

  # Allow editing items in the console/API without Terraform reverting them.
  lifecycle {
    ignore_changes = [item]
  }
}
