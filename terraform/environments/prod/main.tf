module "platform" {
  source = "../../modules/platform"

  environment           = "prod"
  region                = "eu-west-3"
  account_id            = var.expected_account_id
  vpc_cidr              = "10.30.0.0/16"
  instance_type         = "t3.medium"
  db_instance_class     = "db.t4g.medium"
  db_multi_az           = true
  backup_retention_days = 14
  deletion_protection   = true
  log_retention_days    = 30

  # The trail is account-level and owned by the DEV root in the shared account.
  enable_audit_trail = false

  connectivity_mode  = var.connectivity_mode
  availability_zones = var.availability_zones
  ami_id             = var.ami_id
  db_engine_version  = var.db_engine_version
  certificate_arn    = var.certificate_arn
  rds_ca_bundle      = var.rds_ca_bundle
}
