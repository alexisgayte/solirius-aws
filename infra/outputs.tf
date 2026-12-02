output "github_actions_role_arn" {
  description = "ARN assumed by the GitHub Actions deployment workflow"
  value       = module.iam.github_actions_role_arn
}

output "artifact_bucket_name" {
  description = "Name of the S3 bucket used for pipeline artifacts"
  value       = module.s3.bucket_name
}

output "database_endpoint" {
  description = "Private endpoint of the Terraform-managed SQL Server"
  value       = module.database.database_endpoint
}

output "database_port" {
  description = "Port of the Terraform-managed SQL Server"
  value       = module.database.database_port
}

output "database_secret_arn" {
  description = "ARN of the RDS-managed master credentials secret"
  value       = module.database.database_secret_arn
}

output "lambda_security_group_id" {
  description = "Security group ID used by the Lambda function"
  value       = module.database.lambda_security_group_id
}

output "lambda_subnet_one" {
  description = "First private subnet ID used by the Lambda function"
  value       = module.database.lambda_subnet_one
}

output "lambda_subnet_two" {
  description = "Second private subnet ID used by the Lambda function"
  value       = module.database.lambda_subnet_two
}
