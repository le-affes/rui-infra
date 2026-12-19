terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.23, < 7.0"
    }
  }
  backend "s3" {}
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [var.aws_account_id]
  default_tags { tags = { Project = "Rui", Purpose = "integration-tests", ManagedBy = "Terraform" } }
}

resource "aws_dynamodb_table" "test" {
  for_each     = toset(["data", "identity"])
  name         = "${var.name_prefix}-test-${each.key}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "pk"
  range_key    = "sk"
  attribute {
    name = "pk"
    type = "S"
  }
  attribute {
    name = "sk"
    type = "S"
  }
  # false selects the AWS-owned key; DynamoDB still encrypts at rest.
  server_side_encryption { enabled = false }
  point_in_time_recovery { enabled = false }
  tags = { DataClassification = "synthetic-only" }
}

data "aws_iam_policy_document" "test" {
  statement {
    sid = "OnlyTestTables"
    actions = [
      "dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem",
      "dynamodb:DeleteItem", "dynamodb:Query", "dynamodb:ConditionCheckItem"
    ]
    resources = [for table in aws_dynamodb_table.test : table.arn]
  }
}

output "test_data_table" { value = aws_dynamodb_table.test["data"].name }
output "test_identity_table" { value = aws_dynamodb_table.test["identity"].name }
output "test_policy_json" { value = data.aws_iam_policy_document.test.json }
