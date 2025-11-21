# Terraform Module: AWS Secrets Manager with Automatic Rotation

This module provisions an AWS Secrets Manager secret with optional replication, custom KMS encryption, automatic rotation, and fine-grained access control. It also deploys a Lambda function to handle secret rotation.

## Features

- Create a Secrets Manager secret with a custom naming convention: `<environment>/<service>/<name>`
- Automatic secret rotation using a Lambda function
- Support for ephemeral credentials
- Optional cross-region secret replication
- Optional custom or auto-created KMS key for encryption
- Fine-grained resource-based access control policies
- Integration with AWS CloudWatch Logs for Lambda execution tracking

## Best Practices Followed
- Secrets are injected as variables as part of CI/CD pipeline and not via plain text.
- Naming convention for the secret `<environment>/<service>/<name>` to easily track the secret that belongs to which team.
- Secrets are marked as sensitve to mask the value in terraform state and terraform output
- Ephemeral/temporary credentials are generated when required and not persisted in terraform state
- A lambda function is configured to rotate secrets after 7 days
- Secret variables are passed via Github Actions and not stored in plain text.
- Evenry secret is encrypted with a Customer Managed Encrypted Key other than the default key with rotation of the keys enabled.
- Tagging is enforced to enable easy tracking of AWS resources.

## Usage
This Terraform module manages two types of secrets: ephemeral and persistent (non-ephemeral) secrets.
- Ephemeral Secrets
    - Designed for temporary credentials.
    - Generated dynamically each time the module is applied.
    - Not tracked in Terraform state, reducing the risk of exposing sensitive values.

- Persistent Secrets
    - Long-lived secrets managed by Terraform.
    - Marked as sensitive, so their contents are hidden in the Terraform state and CLI output.
    - Changes to these secrets are tracked and applied through Terraform.

**NOTE**: This module is versioned. Teams are encouraged to always use the latest stable version to benefit from improvements, security fixes, and best practices.

Creating non ephemeral secrets with replication enabled:

```hcl
module "db_password" {
  source        = "github.com/Felistas/aws-secrets-manager.git?ref=v1.1.0"
  name          = "db_password"
  secret_string = var.secret_string
  description   = "Payments database password"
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

Creating ephemeral secrets:

```hcl
module "api_key" {
  source                         = "github.com/Felistas/aws-secrets-manager.git?ref=v1.1.0"
  name                           = "api_key"
  generate_temporary_credentials = true
  description                    = "Procurement service api key"
  environment                    = "live"
  service_name                   = "procurement"
  tags = {
    squad = "procurement"
    tribe = "scm"
  }
  replica = {
    "us-east-1" : {
      region : "us-east-1"
    }
  }
}
```
