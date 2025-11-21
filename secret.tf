/*
Primary AWS Secrets Manager Secret
# Creates the main secret resource
# Supports custom KMS key or creates one automatically
# Allows secret replica configuration across regions
# Enforces organizational tagging standards
*/
resource "aws_secretsmanager_secret" "this" {
  # Secret name structured as <environment>/<service>/<name> to enforce a consistent naming convention
  name                    = "${var.environment}/${var.service_name}/${var.name}"
  region                  = var.region
  description             = var.description
  kms_key_id              = coalesce(var.kms_key_id, aws_kms_key.this[0].arn)
  name_prefix             = var.name_prefix
  recovery_window_in_days = var.recovery_window_in_days

  dynamic "replica" {
    for_each = var.replica != null ? var.replica : {}

    content {
      kms_key_id = replica.value.kms_key_id
      region     = coalesce(replica.value.region, replica.key)
    }
  }
  force_overwrite_replica_secret = var.force_overwrite_replica_secret
  tags                           = var.tags
}

/*
This resource block creates ephemeral passwords designed for temporary use.
*/
ephemeral "random_password" "random_password" {
  count            = var.generate_temporary_credentials ? 1 : 0
  length           = 16
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

/*
Secret Version Resource
- Stores secret value
- Supports custom version stages
- Only emphemeral and persistent secret can be used at one time and not both at the same time.
*/
resource "aws_secretsmanager_secret_version" "this" {
  secret_id                = aws_secretsmanager_secret.this.id
  region                   = var.region
  secret_string            = var.secret_string
  secret_binary            = var.secret_binary
  secret_string_wo         = var.generate_temporary_credentials ? ephemeral.random_password.random_password[0].result : null
  secret_string_wo_version = var.generate_temporary_credentials ? var.secret_string_wo_version : null
  version_stages           = var.version_stages
}

/*
Secret Rotation Configuration
# Enables automatic rotation for the secret
# Links to a rotation Lambda function
# Automatically rotates secrets after 7 days unless the user specifies a different no. of days
*/
resource "aws_secretsmanager_secret_rotation" "example" {
  secret_id           = aws_secretsmanager_secret.this.id
  rotation_lambda_arn = aws_lambda_function.secret_rotation.arn

  rotation_rules {
    automatically_after_days = var.automatically_after_days
  }
}

/*
IAM Policy Document for Resource-Based Secret Policy
# Only created when policy_documents variable is provided
# Builds IAM statements using dynamic blocks
*/
data "aws_iam_policy_document" "this" {
  count = var.policy_documents != null ? 1 : 0

  dynamic "statement" {
    for_each = coalesce(var.policy_documents, {})
    content {
      sid    = statement.value.sid
      effect = statement.value.effect

      dynamic "principals" {
        for_each = statement.value.principals != null ? statement.value.principals : []
        content {
          type        = principals.value.type
          identifiers = principals.value.identifiers
        }
      }

      actions     = statement.value.actions
      not_actions = statement.value.not_actions
      resources   = statement.value.resources

      dynamic "not_principals" {
        for_each = statement.value.not_principals != null ? statement.value.not_principals : []
        content {
          type        = not_principals.value.type
          identifiers = not_principals.value.identifiers
        }
      }

      dynamic "condition" {
        for_each = statement.value.condition != null ? statement.value.condition : []
        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

/*
Resource-Based Policy to the Secret
# Ensures fine-grained access control using the generated policy
*/
resource "aws_secretsmanager_secret_policy" "this" {
  count      = var.policy_documents != null ? 1 : 0
  secret_arn = aws_secretsmanager_secret.this.arn
  policy     = data.aws_iam_policy_document.this[0].json
}

/*
KMS Key (optional – created only if kms_key_id not provided)
# Generates a Customer Managed Key (CMK) for secret encryption
*/
resource "aws_kms_key" "this" {
  count = var.kms_key_id == null ? 1 : 0

  description             = "KMS key for Secrets Manager secret"
  enable_key_rotation     = true
  deletion_window_in_days = var.deletion_window_in_days
  policy                  = data.aws_iam_policy_document.kms_key_policy[0].json

  tags = var.tags
}

data "aws_iam_policy_document" "kms_key_policy" {
  count = var.kms_key_id == null ? 1 : 0

  statement {
    sid = "Allow Secrets Manager to use key"
    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey"
    ]
    principals {
      type        = "Service"
      identifiers = ["secretsmanager.amazonaws.com"]
    }
    resources = ["*"]
  }

  # Required to allow account administrators to fully manage the KMS key,
  # including updating the key policy. Without an AWS principal with full access,
  # KMS will reject the key creation (MalformedPolicyDocumentException) because
  # service principals like Secrets Manager cannot manage key policies. 
  statement {
    sid = "AllowAccountAdminFullAccess"
    actions = [
      "kms:*"
    ]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    resources = ["*"]
  }
}

data "aws_caller_identity" "current" {}

/*
KMS Alias for the Auto-Created CMK
# Provides human-readable alias for easier management
*/
resource "aws_kms_alias" "secret_cmk_alias" {
  count = var.kms_key_id == null ? 1 : 0

  name          = "alias/${var.environment}/${var.service_name}/${var.name}-secret-key"
  target_key_id = aws_kms_key.this[0].id
}
