terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }

  backend "s3" {}
}

variable "github_repository" {
  description = "GitHub repository in owner/repository format"
  type        = string
}

variable "github_owner_id" {
  description = "Immutable GitHub owner ID used in the OIDC subject"
  type        = string
  default     = "7965274"
}

variable "github_repository_id" {
  description = "Immutable GitHub repository ID used in the OIDC subject"
  type        = string
  default     = "1479681966"
}

variable "terraform_role_name" {
  description = "Name of the pre-created GitHub Actions Terraform role"
  type        = string
  default     = "solirius-terraform-github-actions"
}

variable "terraform_state_bucket" {
  description = "S3 bucket used for the Terraform remote state"
  type        = string
}

variable "terraform_state_key" {
  description = "S3 object key used for the Terraform remote state"
  type        = string
}

variable "github_branch" {
  description = "GitHub branch allowed to trigger and assume the deployment role"
  type        = string
  default     = "main"
}

variable "app_stack_name" {
  description = "CloudFormation stack name deployed by GitHub Actions"
  type        = string
  default     = "node-web-api-dev"
}

variable "environment_name" {
  description = "Environment name used to name pipeline resources"
  type        = string
  default     = "dev"
}

variable "db_instance_class" {
  description = "RDS SQL Server instance class"
  type        = string
  default     = "db.t3.medium"
}

variable "db_allocated_storage" {
  description = "RDS SQL Server allocated storage in GiB"
  type        = number
  default     = 20

  validation {
    condition     = var.db_allocated_storage >= 20 && var.db_allocated_storage <= 16384
    error_message = "db_allocated_storage must be between 20 and 16384 GiB."
  }
}

variable "db_username" {
  description = "RDS master username passed to the application deployment"
  type        = string
  default     = "apiadmin"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC hosting Lambda and RDS"
  type        = string
  default     = "10.40.0.0/16"
}
