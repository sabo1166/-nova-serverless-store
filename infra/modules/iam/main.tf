data "aws_partition" "current" {}
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

locals {
  # The log group itself is created by the lambda module. Its ARN is built from the function
  # name here so the two modules do not depend on each other (no circular dependency).
  log_group_arns = {
    for key, role in var.lambda_roles :
    key => "arn:${data.aws_partition.current.partition}:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/${role.function_name}:*"
  }
}

data "aws_iam_policy_document" "assume_lambda" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  for_each = var.lambda_roles

  name               = "${each.value.function_name}-role"
  assume_role_policy = data.aws_iam_policy_document.assume_lambda.json
}

data "aws_iam_policy_document" "this" {
  for_each = var.lambda_roles

  dynamic "statement" {
    for_each = each.value.statements

    content {
      effect    = "Allow"
      actions   = statement.value.actions
      resources = statement.value.resources
    }
  }

  statement {
    effect    = "Allow"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = [local.log_group_arns[each.key]]
  }
}

resource "aws_iam_role_policy" "this" {
  for_each = var.lambda_roles

  name   = "${each.value.function_name}-policy"
  role   = aws_iam_role.this[each.key].id
  policy = data.aws_iam_policy_document.this[each.key].json
}
