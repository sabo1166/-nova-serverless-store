terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.6"
    }
  }
}

# Credentials come from the environment (GitHub Actions secrets / AWS profile), never from code.
provider "aws" {
  region = var.aws_region

  # Every taggable resource in every module inherits these tags.
  default_tags {
    tags = local.tags
  }
}

# WAF web ACLs that protect CloudFront must live in us-east-1.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = local.tags
  }
}
