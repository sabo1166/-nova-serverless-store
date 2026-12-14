variable "name_prefix" {
  description = "Prefix for table names. A table with key `products` is named `<name_prefix>-products`."
  type        = string
}

variable "tables" {
  description = "Tables to create, keyed by name suffix. Key attributes are always strings (type S)."
  type = map(object({
    hash_key  = string
    range_key = optional(string)
  }))
}

variable "point_in_time_recovery" {
  description = "Enable point-in-time recovery on every table."
  type        = bool
  default     = true
}

variable "seed_items" {
  description = <<-EOT
    Optional initial items, keyed by a unique id. `table` is a key of `tables`; `item` is the item in
    DynamoDB JSON (e.g. jsonencode({ id = { S = "p-1" } })). Terraform never overwrites an item after creation.
  EOT
  type = map(object({
    table = string
    item  = string
  }))
  default = {}
}
