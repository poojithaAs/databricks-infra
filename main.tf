terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# 1️⃣ Reference existing VPC (do not create new)
data "aws_vpc" "selected" {
  id = var.vpc_id
}

# 2️⃣ Reference existing subnets
data "aws_subnets" "private_subnets" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

# 3️⃣ Reference existing security group
data "aws_security_group" "selected" {
  id = var.security_group_id
}

# 4️⃣ Create or reference Secrets Manager
resource "aws_secretsmanager_secret" "databricks_secret" {
  name        = "${var.project_name}-databricks-secret"
  description = "Stores Databricks workspace URL, token, and job_id"
}

# 5️⃣ IAM Role for Lambda
resource "aws_iam_role" "lambda_role" {
  name_prefix = "${var.project_name}-lambda-role-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

# 6️⃣ Attach required policies
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "lambda_vpc" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# 7️⃣ Output references for Lambda repo
output "lambda_role_arn" {
  value = aws_iam_role.lambda_role.arn
}

output "databricks_secret_name" {
  value = aws_secretsmanager_secret.databricks_secret.name
}

output "subnet_ids" {
  value = data.aws_subnets.private_subnets.ids
}

output "security_group_id" {
  value = data.aws_security_group.selected.id
}
