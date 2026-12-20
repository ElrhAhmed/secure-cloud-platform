module "platform" {
  source = "../../modules/platform"

  environment           = "staging"
  region                = "eu-west-3"
  account_id            = var.expected_account_id
  vpc_cidr              = "10.20.0.0/16"
  instance_type         = "t3.small"
  db_instance_class     = "db.t4g.small"
  db_multi_az           = false
  backup_retention_days = 7
  deletion_protection   = true
  log_retention_days    = 7

  # The trail is account-level and owned by the DEV root in the shared account.
  enable_audit_trail = false

  connectivity_mode  = var.connectivity_mode
  availability_zones = var.availability_zones
  ami_id             = var.ami_id
  db_engine_version  = var.db_engine_version
  certificate_arn    = var.certificate_arn
  rds_ca_bundle      = var.rds_ca_bundle
}
