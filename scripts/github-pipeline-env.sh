# Local environment template for the Terraform and API deployment workflows.
# Replace REPLACE_ME values, then source this file in Bash:
#   source scripts/github-pipeline-env.sh
# This only affects the current shell; it does not configure GitHub repository variables.

export AWS_REGION="eu-north-1"
export AWS_DEFAULT_REGION="eu-north-1"

# Terraform infrastructure workflow and Terraform inputs.
export TERRAFORM_ROLE_ARN="arn:aws:iam::318181008749:role/solirius-terraform-github-actions"
export TF_STATE_BUCKET="terraform-318181008749-eu-north-1-an"
export TF_STATE_KEY="node-web-api/terraform.tfstate"
export TF_VAR_terraform_role_name="solirius-terraform-github-actions"
export TF_VAR_terraform_state_bucket="$TF_STATE_BUCKET"
export TF_VAR_terraform_state_key="$TF_STATE_KEY"
export TF_VAR_github_repository="alexisgayte/solirius-aws"
export TF_VAR_github_branch="main"
export TF_VAR_app_stack_name="node-web-api-dev"
export TF_VAR_environment_name="dev"
export TF_VAR_db_instance_class="db.t3.medium"
export TF_VAR_db_allocated_storage="20"
export TF_VAR_db_username="apiadmin"
export TF_VAR_vpc_cidr="10.40.0.0/16"

# API deployment workflow. Replace these with Terraform outputs after apply.
export AWS_ROLE_ARN="arn:aws:iam::318181008749:role/dev-node-api-github-actions"
export APP_STACK_NAME="node-web-api-dev"
export ARTIFACT_BUCKET="REPLACE_ME_WITH_artifact_bucket_name"
export ENVIRONMENT_NAME="dev"
export DB_USERNAME="apiadmin"
export DB_SECRET_ARN="REPLACE_ME_WITH_database_secret_arn"
export LAMBDA_SECURITY_GROUP_ID="REPLACE_ME_WITH_lambda_security_group_id"
export LAMBDA_SUBNET_ONE="REPLACE_ME_WITH_lambda_subnet_one"
export LAMBDA_SUBNET_TWO="REPLACE_ME_WITH_lambda_subnet_two"
