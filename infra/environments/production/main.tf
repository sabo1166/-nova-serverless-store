data "aws_caller_identity" "current" {}

locals {
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }

  # Paths are relative to this root module so saved plans stay portable between CI jobs.
  backend_dir = "${path.root}/../../../backend"
  build_dir   = "${path.root}/.build"

  frontend_bucket_name = "${var.project}-${var.environment}-frontend-${data.aws_caller_identity.current.account_id}"
  trail_bucket_name    = "${var.project}-${var.environment}-cloudtrail-${data.aws_caller_identity.current.account_id}"

  # Sample catalog so the store is not empty after the first deploy.
  seed_products = {
    "p-001" = { name = "Nova Wireless Headphones", description = "Noise-cancelling over-ear headphones.", price = "79.99", category = "Audio" }
    "p-002" = { name = "Nova Smart Watch", description = "Fitness tracking with 7-day battery.", price = "129.00", category = "Wearables" }
    "p-003" = { name = "Nova Mechanical Keyboard", description = "Hot-swappable switches, RGB backlight.", price = "59.50", category = "Computer accessories" }
    "p-004" = { name = "Nova USB-C Hub", description = "7-in-1 hub with HDMI and card reader.", price = "34.90", category = "Computer accessories" }
    "p-005" = { name = "Nova Ergonomic Mouse", description = "Silent clicks, 70-day battery.", price = "24.99", category = "Computer accessories" }
    "p-006" = { name = "Nova Bluetooth Speaker", description = "Waterproof, 20h playtime.", price = "45.00", category = "Audio" }
    "p-007" = { name = "Nova Wireless Earbuds", description = "Active noise cancelling, 30h with the case.", price = "59.99", category = "Audio" }
    "p-008" = { name = "Nova Studio Microphone", description = "USB-C condenser mic for calls and podcasts.", price = "89.00", category = "Audio" }
    "p-009" = { name = "Nova Sport Earphones", description = "Sweat-resistant neckband, 12h battery.", price = "29.99", category = "Audio" }
    "p-010" = { name = "Nova Mini Soundbar", description = "Compact desk soundbar with Bluetooth 5.3.", price = "99.00", category = "Audio" }
    "p-011" = { name = "Nova Kids Headphones", description = "Volume limited to 85 dB, foldable.", price = "34.50", category = "Audio" }
    "p-012" = { name = "Nova Fitness Band", description = "Heart rate, sleep and step tracking.", price = "49.99", category = "Wearables" }
    "p-013" = { name = "Nova Smart Ring", description = "Sleep and recovery insights, titanium shell.", price = "199.00", category = "Wearables" }
    "p-014" = { name = "Nova GPS Running Watch", description = "Dual-band GPS, 14-day battery.", price = "249.00", category = "Wearables" }
    "p-015" = { name = "Nova Kids Smart Watch", description = "Calls, location sharing and school mode.", price = "79.00", category = "Wearables" }
    "p-016" = { name = "Nova Watch Charging Dock", description = "Magnetic nightstand dock for Nova watches.", price = "19.99", category = "Wearables" }
    "p-017" = { name = "Nova Wireless Charger", description = "15W Qi pad with USB-C cable.", price = "27.50", category = "Computer accessories" }
    "p-018" = { name = "Nova 1080p Webcam", description = "Autofocus, dual mics, privacy shutter.", price = "54.99", category = "Computer accessories" }
    "p-019" = { name = "Nova Laptop Stand", description = "Aluminium stand with 6 height levels.", price = "39.99", category = "Computer accessories" }
    "p-020" = { name = "Nova Portable SSD 1TB", description = "USB-C 10 Gbps, pocket-sized.", price = "89.99", category = "Computer accessories" }
    "p-021" = { name = "Nova Power Bank 20000", description = "65W USB-C PD, charges laptops.", price = "44.99", category = "Computer accessories" }
    "p-022" = { name = "Nova Desk Mat XL", description = "Water-resistant with stitched edges.", price = "19.50", category = "Computer accessories" }
    "p-023" = { name = "Nova 65W GaN Charger", description = "Three ports, foldable plug.", price = "39.00", category = "Computer accessories" }
    "p-024" = { name = "Nova Numeric Keypad", description = "Wireless 22-key keypad.", price = "22.00", category = "Computer accessories" }
  }

  # Lambda functions from the architecture diagram. `dir` is the folder under backend/.
  functions = {
    products = {
      name    = "${var.project}-products"
      dir     = "nova-products"
      timeout = 10
      env = {
        TABLE_PRODUCTS = module.dynamodb.table_names["products"]
      }
    }
    cart = {
      name    = "${var.project}-cart"
      dir     = "nova-cart"
      timeout = 10
      env = {
        TABLE_CART     = module.dynamodb.table_names["cart"]
        TABLE_PRODUCTS = module.dynamodb.table_names["products"]
      }
    }
    orders = {
      name    = "${var.project}-orders"
      dir     = "nova-orders"
      timeout = 15
      env = {
        TABLE_ORDERS   = module.dynamodb.table_names["orders"]
        TABLE_CART     = module.dynamodb.table_names["cart"]
        TABLE_PRODUCTS = module.dynamodb.table_names["products"]
        QUEUE_URL      = module.sqs.queue_url
      }
    }
    order_processor = {
      name    = "${var.project}-order-processor"
      dir     = "nova-order-processor"
      timeout = 30
      env = {
        TABLE_ORDERS   = module.dynamodb.table_names["orders"]
        EVENT_BUS_NAME = module.eventbridge.bus_name
      }
    }
  }

  # Least-privilege statements per function (actions + resources only).
  function_policies = {
    products = [
      {
        actions   = ["dynamodb:GetItem", "dynamodb:Scan"]
        resources = [module.dynamodb.table_arns["products"]]
      },
    ]
    cart = [
      {
        actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:DeleteItem", "dynamodb:Query"]
        resources = [module.dynamodb.table_arns["cart"]]
      },
      {
        actions   = ["dynamodb:GetItem"]
        resources = [module.dynamodb.table_arns["products"]]
      },
    ]
    orders = [
      {
        actions   = ["dynamodb:PutItem", "dynamodb:Query"]
        resources = [module.dynamodb.table_arns["orders"]]
      },
      {
        actions   = ["dynamodb:Query", "dynamodb:DeleteItem"]
        resources = [module.dynamodb.table_arns["cart"]]
      },
      {
        actions   = ["dynamodb:GetItem"]
        resources = [module.dynamodb.table_arns["products"]]
      },
      {
        actions   = ["sqs:SendMessage"]
        resources = [module.sqs.queue_arn]
      },
    ]
    order_processor = [
      {
        actions   = ["dynamodb:UpdateItem"]
        resources = [module.dynamodb.table_arns["orders"]]
      },
      {
        actions   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
        resources = [module.sqs.queue_arn]
      },
      {
        actions   = ["events:PutEvents"]
        resources = [module.eventbridge.bus_arn]
      },
    ]
  }

  # Which Lambda serves each route and whether a Cognito JWT is required.
  routes = {
    "GET /products"             = { function = "products", authorized = false }
    "GET /products/{id}"        = { function = "products", authorized = false }
    "GET /cart"                 = { function = "cart", authorized = true }
    "POST /cart"                = { function = "cart", authorized = true }
    "DELETE /cart/{product_id}" = { function = "cart", authorized = true }
    "GET /orders"               = { function = "orders", authorized = true }
    "POST /orders"              = { function = "orders", authorized = true }
  }

  # Everything except the SQS consumer is invoked by API Gateway.
  api_function_keys = [for key in keys(local.functions) : key if key != "order_processor"]
}

# Module dependency graph (no cycles):
#   dynamodb, sqs, eventbridge, cognito, sns, waf, s3_frontend, s3_trail   (no inputs from other modules)
#   iam        <- dynamodb, sqs, eventbridge
#   lambda     <- iam, dynamodb, sqs, eventbridge
#   cloudfront <- waf, s3_frontend
#   api_gateway<- lambda, cognito, cloudfront
#   monitoring <- sns, lambda, sqs, api_gateway
#   cloudtrail <- s3_trail

# ---- Data layer ----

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
        category    = { S = product.category }
      })
    }
  }
}

# ---- Asynchronous order processing ----

module "sqs" {
  source = "../../modules/sqs"

  queue_name = "${var.project}-orders-queue"
  dlq_name   = "${var.project}-orders-dlq"
  # Must be >= the order processor Lambda timeout.
  visibility_timeout_seconds = 60
}

module "eventbridge" {
  source = "../../modules/eventbridge"

  bus_name = "${upper(var.project)}-Order-Events"
}

# ---- Compute ----

module "iam" {
  source = "../../modules/iam"

  lambda_roles = {
    for key, fn in local.functions : key => {
      function_name = fn.name
      statements    = local.function_policies[key]
    }
  }
}

module "lambda" {
  source = "../../modules/lambda"

  functions = {
    for key, fn in local.functions : key => {
      function_name = fn.name
      source_file   = "${local.backend_dir}/${fn.dir}/handler.py"
      role_arn      = module.iam.role_arns[key]
      timeout       = fn.timeout
      memory_size   = 256
      environment   = fn.env
    }
  }

  # Shared helpers are bundled into every function package.
  shared_source_files = ["${local.backend_dir}/common/common.py"]
  build_dir           = local.build_dir
  log_retention_days  = var.log_retention_days

  event_source_mappings = {
    orders = {
      function                = "order_processor"
      event_source_arn        = module.sqs.queue_arn
      batch_size              = 10
      function_response_types = ["ReportBatchItemFailures"]
    }
  }
}

# ---- Authentication and API ----

module "cognito" {
  source = "../../modules/cognito"

  name_prefix = var.project
}

module "api_gateway" {
  source = "../../modules/api-gateway"

  name                  = "${var.project}-store-api"
  cors_allowed_origins  = concat(["https://${module.cloudfront.domain_name}"], var.extra_cors_origins)
  jwt_issuer            = module.cognito.issuer_url
  jwt_audience          = [module.cognito.client_id]
  access_log_group_name = "/aws/apigateway/${var.project}-store-api"
  log_retention_days    = var.log_retention_days

  lambda_functions = {
    for key in local.api_function_keys : key => {
      function_name = module.lambda.function_names[key]
      invoke_arn    = module.lambda.invoke_arns[key]
    }
  }

  routes = local.routes
}

# ---- Frontend delivery ----

module "waf" {
  source = "../../modules/waf"

  # WAF web ACLs for CloudFront must be created in us-east-1.
  providers = {
    aws = aws.us_east_1
  }

  name               = "${var.project}-frontend-waf"
  rate_limit         = var.waf_rate_limit
  metric_name_prefix = var.project
}

module "s3_frontend" {
  source = "../../modules/s3"

  bucket_name = local.frontend_bucket_name
  # The CloudFront module attaches the bucket policy (needs the distribution ARN).
  create_bucket_policy = false
}

module "cloudfront" {
  source = "../../modules/cloudfront"

  oac_name    = "${var.project}-frontend-oac"
  comment     = "${var.project} storefront"
  web_acl_arn = module.waf.web_acl_arn

  origin_bucket_id                   = module.s3_frontend.bucket_id
  origin_bucket_arn                  = module.s3_frontend.bucket_arn
  origin_bucket_regional_domain_name = module.s3_frontend.bucket_regional_domain_name
  origin_bucket_base_policy_json     = module.s3_frontend.secure_transport_policy_json
}

# ---- Alerting and audit ----

module "sns" {
  source = "../../modules/sns"

  topic_name      = "${var.project}-alarms"
  email_endpoints = var.alarm_email == "" ? [] : [var.alarm_email]
}

module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix           = var.project
  alarm_actions         = [module.sns.topic_arn]
  lambda_function_names = module.lambda.function_names
  dlq_name              = module.sqs.dlq_name
  api_id                = module.api_gateway.api_id
}

module "s3_trail" {
  source = "../../modules/s3"

  bucket_name = local.trail_bucket_name
  # The CloudTrail module attaches the bucket policy (needs CloudTrail write statements).
  create_bucket_policy               = false
  expiration_days                    = 365
  noncurrent_version_expiration_days = 30
}

module "cloudtrail" {
  source = "../../modules/cloudtrail"

  trail_name              = "${var.project}-audit"
  bucket_id               = module.s3_trail.bucket_id
  bucket_arn              = module.s3_trail.bucket_arn
  bucket_base_policy_json = module.s3_trail.secure_transport_policy_json
}
