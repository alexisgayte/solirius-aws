# AWS Node.js Web API

This solution deploys:

- A public HTTP API Gateway API backed by an AWS Lambda Node.js function.
- A private RDS for SQL Server Express instance in a dedicated VPC.
- Lambda and RDS in private subnets with database access restricted to Lambda.
- A private Secrets Manager VPC endpoint, accessible only by Lambda, for retrieving the RDS-managed credentials.
- A GitHub Actions workflow that deploys API changes using GitHub OIDC.

## Prerequisites

- AWS account with permissions for Terraform-managed AWS resources, CloudFormation, SAM, Lambda, API Gateway, RDS, VPC, IAM, S3, and an IAM OIDC provider.
- Terraform, AWS CLI, and SAM CLI for local validation.
- A GitHub repository containing this source.

## Provision AWS infrastructure

Terraform creates the private VPC, RDS SQL Server instance, Secrets Manager VPC endpoint, SAM artifact bucket, GitHub OIDC provider, and a deployment role restricted to the configured repository and branch. The interface endpoint lets the Lambda retrieve its RDS-managed credentials without adding internet access to the private subnets.

GitHub's immutable OIDC subject is used for the deployment role. The `github_owner_id` and `github_repository_id` Terraform variables default to this repository's IDs; update them when adapting the configuration to another repository. The trust subject has the form `repo:owner@owner-id/repository@repository-id:ref:refs/heads/branch`.

The infrastructure workflow uses an S3 remote backend so state persists between runs. Before its first run, create a private, versioned, encrypted S3 bucket for Terraform state and a dedicated IAM role trusted for GitHub OIDC from this repository's `main` branch. That role must be allowed to manage the Terraform resources and read/write the state bucket; do not use the narrower API deployment role. The workflow is manual: it always creates a plan, and applies it only when **Apply the generated Terraform plan** is selected.

The Terraform configuration manages the runner role's state-bucket inline policy, but the role and its initial state access are bootstrap resources: they must exist before Terraform can initialize its backend. After adding this configuration to an existing deployment, import the already-created policy into Terraform state using an AWS operator profile:

```bash
terraform -chdir=infra import \
  module.iam.aws_iam_role_policy.terraform_backend \
  "solirius-terraform-github-actions:TerraformStateBackendAccess"
```

The next operator-run plan will include the read-only `iam:GetRolePolicy` permission Terraform needs to refresh this managed inline policy. Apply that change with the operator profile; the GitHub role is intentionally not allowed to modify its own IAM permissions.

Because the OIDC provider is needed to assume the Terraform role before Terraform runs, import the pre-created provider into the remote state once using an AWS operator profile:

```bash
terraform -chdir=infra init \
  -backend-config="bucket=$TF_STATE_BUCKET" \
  -backend-config="key=$TF_STATE_KEY" \
  -backend-config="region=$AWS_REGION" \
  -backend-config="use_lockfile=true"
terraform -chdir=infra import \
  module.iam.aws_iam_openid_connect_provider.github \
  "arn:aws:iam::318181008749:oidc-provider/token.actions.githubusercontent.com"
```

This is the workflow-first bootstrap: the provider and dedicated Terraform role exist before the workflow runs. Alternatively, an AWS operator can initialize the backend and apply Terraform locally; that apply creates the OIDC provider and records it in state, so the import above is not needed. If the provider already exists before a local apply, import it first to avoid a duplicate.

For an existing deployment with local Terraform state, back up that state and add `-migrate-state` to the first `terraform init` command when moving it into the S3 backend. Do not run the infrastructure workflow until the state has been migrated.

Set these GitHub repository variables before running the infrastructure workflow:

| Variable | Value |
| --- | --- |
| `AWS_REGION` | AWS region for this deployment |
| `TERRAFORM_ROLE_ARN` | ARN of the dedicated Terraform execution role |
| `TF_STATE_BUCKET` | Name of the pre-created Terraform state bucket |
| `TF_STATE_KEY` | State object key, for example `node-web-api/terraform.tfstate` |

Open **Actions -> Terraform infrastructure -> Run workflow** on `main`. Leave the apply input unchecked to inspect a plan only; select it to apply the plan created during that run. Terraform 1.10 or later is required for S3 state locking with `use_lockfile`.

Alternatively, an AWS operator can provision the infrastructure directly:

```bash
terraform -chdir=infra init \
  -backend-config="bucket=$TF_STATE_BUCKET" \
  -backend-config="key=$TF_STATE_KEY" \
  -backend-config="region=$AWS_REGION" \
  -backend-config="use_lockfile=true"
terraform -chdir=infra apply \
  -var="terraform_state_bucket=terraform-318181008749-eu-north-1-an" \
  -var="terraform_state_key=node-web-api/terraform.tfstate" \
  -var="github_repository=alexisgayte/solirius-aws" \
  -var="github_branch=main" \
  -var="app_stack_name=node-web-api-dev" \
  -var="environment_name=dev" \
  -var="db_instance_class=db.t3.medium" \
  -var="db_allocated_storage=20" \
  -var="db_username=apiadmin"
```

The RDS-managed database password is stored in Secrets Manager. Terraform does not deploy the API; GitHub Actions does that after repository variables are configured.

## Configure GitHub Actions

Add these **repository variables** under **Settings -> Secrets and variables -> Actions -> Variables**. They are configuration values, not credentials. The AWS role uses OIDC; do not create or store long-lived AWS access keys.

| Variable | Value |
| --- | --- |
| `AWS_REGION` | AWS region used for this deployment |
| `AWS_ROLE_ARN` | `terraform -chdir=infra output -raw github_actions_role_arn` |
| `APP_STACK_NAME` | Same value as Terraform's `app_stack_name` |
| `ARTIFACT_BUCKET` | `terraform -chdir=infra output -raw artifact_bucket_name` |
| `ENVIRONMENT_NAME` | Same value as Terraform's `environment_name` |
| `DB_USERNAME` | Same value as Terraform's `db_username` |
| `DB_SECRET_ARN` | `terraform -chdir=infra output -raw database_secret_arn` |
| `DB_HOST` | `terraform -chdir=infra output -raw database_endpoint` |
| `DB_PORT` | `terraform -chdir=infra output -raw database_port` |
| `LAMBDA_SECURITY_GROUP_ID` | `terraform -chdir=infra output -raw lambda_security_group_id` |
| `LAMBDA_SUBNET_ONE` | `terraform -chdir=infra output -raw lambda_subnet_one` |
| `LAMBDA_SUBNET_TWO` | `terraform -chdir=infra output -raw lambda_subnet_two` |

The workflow at `.github/workflows/deploy.yml` runs on pushes to `main` and can also be started manually. Keep its watched branch aligned with Terraform's `github_branch`; the IAM trust policy permits only that repository and branch. On each run, it installs dependencies, validates and builds the SAM app, then deploys or updates the API stack.

For local commands, edit the `REPLACE_ME` values in `scripts/github-pipeline-env.sh` and source it with `source scripts/github-pipeline-env.sh`. This exports variables only in the current shell; it does not configure GitHub repository variables.

When migrating an existing deployment from CodePipeline/CodeBuild, back up Terraform state and review `terraform -chdir=infra plan` before applying: the obsolete AWS pipeline resources will be removed, while the database and VPC remain Terraform-managed.

## Deploy the application directly

```bash
sam build --template-file template.yaml
sam deploy \
  --stack-name node-web-api-dev \
  --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM \
  --resolve-s3 \
  --parameter-overrides \
    EnvironmentName=dev \
    DbUsername=apiadmin \
    DbSecretArn="$(terraform -chdir=infra output -raw database_secret_arn)" \
    DbHost="$(terraform -chdir=infra output -raw database_endpoint)" \
    DbPort="$(terraform -chdir=infra output -raw database_port)" \
    LambdaSecurityGroupId="$(terraform -chdir=infra output -raw lambda_security_group_id)" \
    LambdaSubnetOne="$(terraform -chdir=infra output -raw lambda_subnet_one)" \
    LambdaSubnetTwo="$(terraform -chdir=infra output -raw lambda_subnet_two)"
```

After deployment, read the `ApiUrl` stack output:

- `GET /` - service status
- `GET /health` - API and database health
- `GET /db` - SQL Server version check

## Future extension

- Database capacity: change `db_instance_class` or `db_allocated_storage` and apply Terraform.
- Multi-AZ and read replicas: adjust the Terraform database module.
- Additional API routes: add routes/events or change the Lambda proxy integration.
- Additional compute: add Lambda functions or extend the existing SAM function resources.
- VPC CIDR: change `vpc_cidr` and apply Terraform; private subnets are generated from it.

Terraform manages the RDS instance and VPC; SAM manages the Lambda function and API. For an existing deployment, do not apply this ownership change directly: first plan a database migration or snapshot restore and safely remove/import the existing CloudFormation resources to avoid conflicting DB identifiers or losing data. The RDS instance is private and has no public endpoint.
