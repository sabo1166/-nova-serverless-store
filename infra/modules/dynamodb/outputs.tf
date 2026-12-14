output "table_names" {
  description = "Table names keyed by the keys of `tables`."
  value       = { for key, table in aws_dynamodb_table.this : key => table.name }
}

output "table_arns" {
  description = "Table ARNs keyed by the keys of `tables`."
  value       = { for key, table in aws_dynamodb_table.this : key => table.arn }
}
