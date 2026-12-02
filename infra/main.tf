module "s3" {
  source = "./modules/s3"
}

module "database" {
  source = "./modules/database"

  environment_name     = var.environment_name
  db_instance_class    = var.db_instance_class
  db_allocated_storage = var.db_allocated_storage
  db_username          = var.db_username
  vpc_cidr             = var.vpc_cidr
}

module "iam" {
  source = "./modules/iam"

  environment_name       = var.environment_name
  app_stack_name         = var.app_stack_name
  artifact_bucket_arn    = module.s3.bucket_arn
  github_repository      = var.github_repository
  github_owner_id        = var.github_owner_id
  github_repository_id   = var.github_repository_id
  github_branch          = var.github_branch
  terraform_role_name    = var.terraform_role_name
  terraform_state_bucket = var.terraform_state_bucket
  terraform_state_key    = var.terraform_state_key
}
