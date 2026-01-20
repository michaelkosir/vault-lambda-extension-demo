variable "aws_region" {
  type        = string
  description = "The AWS region to deploy Vault instances."
}

variable "vpc_id" {
  type        = string
  description = "The VPC ID where Vault instances will be deployed."
}

variable "subnet_id" {
  type        = string
  description = "The subnet ID where Vault instances will be deployed."
}

variable "name" {
  type        = string
  description = "Name to be used as a postfix on AWS resources."
}

variable "user_data" {
  type        = string
  description = "User data script to configure the Vault instance."
}
