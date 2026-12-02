variable "environment_name" {
  description = "Environment name used to name database and network resources"
  type        = string
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
}

variable "db_allocated_storage" {
  description = "RDS allocated storage in GiB"
  type        = number
}

variable "db_username" {
  description = "RDS master username"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the private VPC"
  type        = string
}

data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_region" "current" {}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.environment_name}-node-api"
  }
}

resource "aws_subnet" "private" {
  count = 2

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  route_table_id = aws_route_table.private.id
  subnet_id      = aws_subnet.private[count.index].id
}

resource "aws_security_group" "lambda" {
  name        = "${lower(var.environment_name)}-node-api-lambda"
  description = "Security group for the Node.js Lambda functions"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "secrets_manager" {
  name        = "${lower(var.environment_name)}-node-api-secrets-manager"
  description = "Secrets Manager HTTPS access from Lambda only"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.lambda.id]
  }
}

resource "aws_vpc_endpoint" "secrets_manager" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.secrets_manager.id]
}

resource "aws_security_group" "database" {
  name        = "${lower(var.environment_name)}-node-api-database"
  description = "SQL Server access from Lambda only"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port       = 1433
    to_port         = 1433
    protocol        = "tcp"
    security_groups = [aws_security_group.lambda.id]
  }
}

resource "aws_db_subnet_group" "database" {
  name        = "${lower(var.environment_name)}-node-api"
  description = "Private subnets for SQL Server"
  subnet_ids  = aws_subnet.private[*].id
}

resource "aws_db_instance" "database" {
  identifier                  = "${lower(var.environment_name)}-node-api"
  engine                      = "sqlserver-ex"
  engine_version              = "16.00.4245.2.v1"
  license_model               = "license-included"
  instance_class              = var.db_instance_class
  allocated_storage           = var.db_allocated_storage
  storage_type                = "gp3"
  storage_encrypted           = true
  username                    = var.db_username
  manage_master_user_password = true
  vpc_security_group_ids      = [aws_security_group.database.id]
  db_subnet_group_name        = aws_db_subnet_group.database.name
  publicly_accessible         = false
  backup_retention_period     = 7
  multi_az                    = false
  auto_minor_version_upgrade  = true
  skip_final_snapshot         = false
  final_snapshot_identifier   = "${lower(var.environment_name)}-node-api-final-snapshot"

  tags = {
    Environment = var.environment_name
  }
}

output "database_endpoint" {
  description = "Private SQL Server endpoint"
  value       = aws_db_instance.database.address
}

output "database_port" {
  description = "SQL Server port"
  value       = aws_db_instance.database.port
}

output "database_secret_arn" {
  description = "ARN of the RDS-managed master credentials secret"
  value       = aws_db_instance.database.master_user_secret[0].secret_arn
}

output "lambda_security_group_id" {
  description = "Security group ID used by Lambda"
  value       = aws_security_group.lambda.id
}

output "lambda_subnet_one" {
  description = "First private subnet ID"
  value       = aws_subnet.private[0].id
}

output "lambda_subnet_two" {
  description = "Second private subnet ID"
  value       = aws_subnet.private[1].id
}
