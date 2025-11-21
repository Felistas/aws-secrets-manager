variable "name" {
  description = "AWS Secret name"
  default     = "AWS secret"
  type        = string
}

variable "environment" {
  description = "The environment of the secret"
  default     = "staging"
  type        = string
}

variable "service_name" {
  description = "The micro service name where the secret will be used"
  default     = "infrastructure"
  type        = string
}

variable "deletion_window_in_days" {
  description = "Deletion window for KMS key"
  default     = 7
}

variable "region" {
  description = "AWS region"
  default     = "eu-west-1"
  type        = string
}

variable "description" {
  description = "Brief description of what this secret is used for"
  type        = string
}

variable "recovery_window_in_days" {
  description = "Number of days that AWS Secrets Manager waits before it can delete the secret"
  default     = 7
  type        = number
}

variable "force_overwrite_replica_secret" {
  description = "Specifies whether to overwrite a secret with the same name in the destination region"
  default     = null
  type        = bool
}

variable "generate_temporary_credentials" {
  type        = bool
  description = "Generate temp credentials"
  default     = false
}

variable "tags" {
  # tags are enforced to ensure easy tracking of secrets per team
  description = "A map of tags for the AWS secrets"
  type        = map(string)
}

variable "kms_key_id" {
  description = "ARN or Id of the AWS KMS key used to encrypt the secret values"
  default     = null
  type        = string
}

variable "automatically_after_days" {
  description = "Number of days to automatically rotate secret"
  default     = 7
  type        = number
}

variable "policy_documents" {
  # this is a representation of iam policy document to be attached to the secret
  description = "IAM policy document for custom permissions to the AWS secret"
  type = map(object({
    sid    = optional(string)
    effect = optional(string)
    principals = optional(list(object({
      type        = string
      identifiers = list(string)
    })))
    actions     = optional(list(string))
    not_actions = optional(list(string))
    resources   = optional(list(string))
    condition = optional(list(object({
      test     = string
      values   = list(string)
      variable = string
    })))
    not_principals = optional(list(object({
      type        = string
      identifiers = list(string)
    })))
  }))
  default = null
}

variable "name_prefix" {
  description = "Creates a new secret name begining with the specified prefix"
  default     = null
  type        = string

}

variable "secret_binary" {
  description = "Defines the binary data to encrypt and store in the secret version. It must be provided if neither secret_string nor secret_string_wo is set, and the data must be Base64-encoded"
  type        = string
  default     = null
}

variable "secret_string_wo" {
  description = "Defines the text data to encrypt and store in the secret version. It must be provided if neither secret_binary nor secret_string is set."
  type        = string
  default     = null
  sensitive   = true
}

variable "secret_string_wo_version" {
  description = "Used together with secret_string_wo to trigger an update. Increment this value when an update to secret_string_wo is required."
  type        = number
  default     = 1
}

variable "version_stages" {
  description = "Specifies a list of staging labels that are attached to this version of the secret. A staging label must be unique to a single version of the secret"
  type        = list(string)
  default     = ["AWSCURRENT"]
}

variable "secret_string" {
  description = "Specifies binary data that you want to encrypt and store in this version of the secret. This is required if `secret_string` or `secret_string_wo` is not set. Needs to be encoded to base64"
  type        = string
  default     = null
  sensitive   = true
}

variable "replica" {
  description = "Configuration block to support secret replication"
  type = map(object({
    kms_key_id = optional(string)
    region     = optional(string)
  }))
  default = null
}
