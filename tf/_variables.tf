# AWS Variables
variable "aws_region" {
  description = "The AWS region to deploy resources in"
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "The AWS CLI profile to use"
  default     = "default"
}

variable "vault_lambda_extension" {
  description = "The Vault Lambda extension version"
  default     = "vault-lambda-extension:24"
}
