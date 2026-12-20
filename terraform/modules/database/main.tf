resource "aws_db_subnet_group" "data" {
  name       = var.name
  subnet_ids = var.subnet_ids
  tags       = { Name = var.name }
}

resource "aws_db_parameter_group" "postgres" {
  name   = "${var.name}-postgres16"
  family = "postgres16"

  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }
}

locals {
  # RDS creates these groups itself when they are missing, outside Terraform state and with
  # unlimited retention. Declaring them keeps retention bounded and removes them at teardown.
  log_exports = toset(["postgresql", "upgrade"])
}

resource "aws_cloudwatch_log_group" "exports" {
  for_each = local.log_exports

  # checkov:skip=CKV_AWS_158:AWS-owned CloudWatch Logs encryption; a KMS CMK adds cost outside the lab budget.
  # checkov:skip=CKV_AWS_338:Retention follows the environment profile (DEV 3 days); one year is not needed for disposable data.
  name              = "/aws/rds/instance/${var.name}/${each.key}"
  retention_in_days = var.log_retention_days
}

resource "aws_db_instance" "postgres" {
  # checkov:skip=CKV_AWS_157:Multi-AZ is a profile input. PROD sets it to true; DEV and STAGING run Single-AZ to stay within the lab budget.
  # checkov:skip=CKV_AWS_353:Performance Insights adds cost and is not required for the synthetic workload.
  # checkov:skip=CKV_AWS_118:Enhanced Monitoring adds an IAM role and CloudWatch Logs ingestion; basic RDS metrics and alarms are used instead.
  # checkov:skip=CKV_AWS_293:Deletion protection is a profile input. STAGING and PROD pass true, enforced by validation and tests; disposable DEV passes false.
  identifier                  = var.name
  engine                      = "postgres"
  engine_version              = var.engine_version
  instance_class              = var.instance_class
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "atlasdesk"
  username                    = "atlasadmin"
  port                        = 5432
  manage_master_user_password = true

  iam_database_authentication_enabled = true
  enabled_cloudwatch_logs_exports     = sort(tolist(local.log_exports))

  db_subnet_group_name   = aws_db_subnet_group.data.name
  parameter_group_name   = aws_db_parameter_group.postgres.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  auto_minor_version_upgrade = true
  backup_retention_period    = var.backup_retention_days
  copy_tags_to_snapshot      = true
  deletion_protection        = var.deletion_protection
  delete_automated_backups   = var.disposable
  skip_final_snapshot        = var.disposable
  final_snapshot_identifier  = var.disposable ? null : "${var.name}-final"
  tags                       = { Name = var.name }

  depends_on = [aws_cloudwatch_log_group.exports]
}
