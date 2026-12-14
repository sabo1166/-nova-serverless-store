# Offline test (mock AWS provider: no credentials, no network, nothing is created).
# Guards the physical names that the refactor into modules must not change.
#   terraform init -backend=false && terraform test

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012" # fake, test only
    }
  }

  mock_data "aws_region" {
    defaults = {
      name = "us-east-1"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

mock_provider "aws" {
  alias = "us_east_1"
}

run "physical_names_are_preserved" {
  command = plan

  assert {
    condition = module.dynamodb.table_names == {
      products = "nova-products"
      cart     = "nova-cart"
      orders   = "nova-orders"
    }
    error_message = "DynamoDB table names changed."
  }

  assert {
    condition = module.lambda.function_names == {
      products        = "nova-products"
      cart            = "nova-cart"
      orders          = "nova-orders"
      order_processor = "nova-order-processor"
    }
    error_message = "Lambda function names changed."
  }

  assert {
    condition = module.iam.role_names == {
      products        = "nova-products-role"
      cart            = "nova-cart-role"
      orders          = "nova-orders-role"
      order_processor = "nova-order-processor-role"
    }
    error_message = "Lambda role names changed."
  }

  assert {
    condition     = module.sqs.queue_name == "nova-orders-queue" && module.sqs.dlq_name == "nova-orders-dlq"
    error_message = "SQS queue names changed."
  }

  assert {
    condition     = module.eventbridge.bus_name == "NOVA-Order-Events"
    error_message = "EventBridge bus name changed."
  }

  assert {
    condition     = module.waf.web_acl_name == "nova-frontend-waf"
    error_message = "WAF web ACL name changed."
  }

  assert {
    condition     = module.sns.topic_name == "nova-alarms"
    error_message = "SNS topic name changed."
  }

  assert {
    condition     = module.cloudtrail.trail_name == "nova-audit"
    error_message = "CloudTrail name changed."
  }

  # S3 bucket names/ARNs are not asserted: they are only known after apply (bucket_id waits for
  # Block Public Access, bucket_arn is computed by AWS).
}
