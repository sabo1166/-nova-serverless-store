data "archive_file" "this" {
  for_each = var.functions

  type        = "zip"
  output_path = "${var.build_dir}/${each.value.function_name}.zip"

  source {
    content  = file(each.value.source_file)
    filename = basename(each.value.source_file)
  }

  dynamic "source" {
    for_each = var.shared_source_files

    content {
      content  = file(source.value)
      filename = basename(source.value)
    }
  }
}

resource "aws_cloudwatch_log_group" "this" {
  for_each = var.functions

  name              = "/aws/lambda/${each.value.function_name}"
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "this" {
  for_each = var.functions

  function_name    = each.value.function_name
  role             = each.value.role_arn
  runtime          = var.runtime
  handler          = var.handler
  filename         = data.archive_file.this[each.key].output_path
  source_code_hash = data.archive_file.this[each.key].output_base64sha256
  timeout          = each.value.timeout
  memory_size      = each.value.memory_size

  environment {
    variables = each.value.environment
  }

  # The log group must exist (with our retention) before the function can create it implicitly.
  depends_on = [aws_cloudwatch_log_group.this]
}

resource "aws_lambda_event_source_mapping" "this" {
  for_each = var.event_source_mappings

  event_source_arn        = each.value.event_source_arn
  function_name           = aws_lambda_function.this[each.value.function].arn
  batch_size              = each.value.batch_size
  function_response_types = each.value.function_response_types
}
