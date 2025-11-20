# Terraform Module: AWS Secrets Manager with Automatic Rotation

This module provisions an AWS Secrets Manager secret with optional replication, custom KMS encryption, automatic rotation, and fine-grained access control. It also deploys a Lambda function to handle secret rotation.

## Features

- Create a Secrets Manager secret with a custom naming convention: <environment>/<service>/<name>
- Automatic secret rotation using a Lambda function
- Optional cross-region secret replication
- Optional custom or auto-created KMS key for encryption
- Fine-grained resource-based access control policies
- Integration with AWS CloudWatch Logs for Lambda execution tracking

## Usage
```
module "secret" {
  source        = "../modules"
  name          = "api_key"
  secret_string = var.secret_string
  description   = "Payments api key"
  environment   = "live"
  service_name  = "payments"
  tags = {
    squad = "payments"
    tribe = "finance"
  }
  replica = {
    "us-east-1" : {
      region : "us-east-1"
    }
  }
  policy_documents = {
    read = {
      sid    = "EnableAWSRoleToReadTheSecret"
      effect = "Allow"
      principals = [{
        type        = "AWS"
        identifiers = ["arn:aws:iam::985437859871:payments-role"]
      }]
      actions   = ["secretsmanager:GetSecretValue"]
      resources = ["*"]
    },
    write = {
      sid    = "EnableAnotherAWSRoleToReadTheSecret"
      effect = "Allow"
      principals = [{
        type        = "AWS"
        identifiers = ["arn:aws:iam::985437859871:finance-role"]
      }]
      actions   = ["secretsmanager:GetSecretValue"]
      resources = ["*"]
    }
  }
}
```
