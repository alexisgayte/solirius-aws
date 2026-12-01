---
name: aws-nodejs-api-deployment
description: Create, update, or review AWS infrastructure and CI/CD for a Node.js Web API with AWS Lambda, SQL Server, and automated deployments. Use whenever a task changes or evaluates the app deployment templates, database, or pipeline.
---

# AWS Node.js API deployment requirements

Use this skill when creating or changing the AWS deployment templates, the Node.js API's runtime/deployment configuration, or its CI/CD pipeline. Treat the requirements below as acceptance criteria, not optional suggestions. Inspect the existing templates and application before editing; follow the repository's existing conventions and keep changes scoped to the request.

## Required outcomes

1. **Node.js Web API (a):** Provision a deployable Node.js API on AWS. The API must have a defined entry point, runtime, configuration, and an HTTP entry point. Keep runtime and deployment settings explicit and consistent with the application.
2. **SQL Server (b):** Provision an actual Microsoft SQL Server-compatible database, such as Amazon RDS for SQL Server. Provide a standard, configurable compute size, defaulting to `db.t3.medium` unless the user specifies otherwise. Make storage and other relevant capacity settings configurable too. Do not silently substitute another database engine.
3. **Extensibility (c):** Keep environment names, compute/storage sizing, networking, and application deployment settings configurable. Structure infrastructure in reusable resources/modules where the repository already does so. Adding API routes or capacity should not require replacing the deployment design.
4. **AWS Lambda (d):** The API must be deployable as an AWS Lambda function. Use the repository's supported serverless packaging/deployment approach (currently AWS SAM and CloudFormation); ensure the function handler, runtime, code path, permissions, and any VPC/database settings agree.
5. **Future code deployments (e):** Create or maintain an operational CI/CD pipeline connected to the API's source repository and configured branch. A source change must trigger a pipeline that obtains the new code, builds/packages it, and deploys or updates the Lambda/API stack. Merely provisioning a pipeline without a working application deployment stage does not meet this requirement.

## Implementation and safety rules

- Inspect the application entry point, package scripts/dependencies, infrastructure templates, GitHub Actions workflow, and deployment documentation before making changes.
- Preserve a clear ownership boundary between infrastructure and application deployment. Keep resource identifiers and required outputs/parameters wired through all templates and pipeline stages.
- Keep the database private. Permit database ingress only from the API's security group on the SQL Server port; do not expose the database publicly.
- Never put database passwords, access keys, or other credentials in source, templates, build logs, or plaintext pipeline variables. Use an AWS-managed secret and grant the application/pipeline only the permissions it needs.
- Avoid broad IAM permissions and unrestricted inbound network rules. Do not weaken existing protections to make deployment easier.
- Keep deployment repeatable and safe for updates. Preserve database data; do not introduce destructive replacement/deletion behavior without an explicit request and a documented migration/backup plan.
- Do not deploy to an AWS account unless explicitly asked and authorized. A successful local validation is not proof of a successful live deployment; report that distinction.
- Update deployment documentation when commands, prerequisites, configuration, or outputs change.

## Required workflow

1. Map each of the five required outcomes above to the relevant files/resources and identify any gaps before editing.
2. Implement the smallest cohesive change that meets the criteria. Keep configuration and outputs consistent across Terraform/CloudFormation/SAM and the GitHub Actions workflows.
3. Validate locally using tools available in the repository. Prefer, as applicable:
   - `terraform fmt -check -recursive pipeline`
   - `terraform -chdir=pipeline validate` (initialize providers only if needed)
   - `sam validate --template-file template.yaml`
   - `sam build --template-file template.yaml`
   - focused application tests or build checks
4. Check that the GitHub Actions workflow watches the configured repository/branch, uses short-lived OIDC credentials scoped to that repository/branch, and passes every required deployment parameter. Ensure newly added configuration is available to the deploy command.
5. Keep infrastructure changes separate from application deployments. Infrastructure automation must use persistent, locked Terraform state and a dedicated OIDC role; do not reuse the narrower application deployment role. Do not run `terraform apply`, `sam deploy`, or equivalent against an AWS account unless explicitly authorized.
6. If a validator cannot run because a tool, dependency, or AWS-only prerequisite is unavailable, state the exact limitation; do not claim that validation passed.

## Completion gate

Before reporting completion, provide a concise acceptance checklist with one status for each item:

- **API on AWS:** pass/fail, with the resource or template proving it.
- **SQL Server and standard compute:** pass/fail, including the engine and configurable/default instance class.
- **Extensible configuration:** pass/fail, naming the important adjustable settings.
- **Lambda deployment:** pass/fail, identifying the function and deployment template.
- **Automatic future code deployment:** pass/fail, identifying the GitHub trigger, OIDC role trust, and build/deploy stage.
- **Infrastructure deployment:** pass/fail, identifying the Terraform workflow, remote state/locking, and the separate role it assumes.
- **Validation:** list commands run and their outcomes; clearly identify checks not run.

Do not mark the task complete if any required outcome fails. Explain the gap and either fix it or clearly report what blocks it.
