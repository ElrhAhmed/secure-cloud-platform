module "platform" {
  source = "../../modules/platform"

  environment           = "dev"
  region                = "eu-west-3"
  account_id            = var.expected_account_id
  vpc_cidr              = "10.10.0.0/16"
  instance_type         = "t3.micro"
  db_instance_class     = "db.t4g.micro"
  db_multi_az           = false
  backup_retention_days = 1
  deletion_protection   = false
  log_retention_days    = 3

  # DEV owns the account's single management-events trail.
  enable_audit_trail = var.enable_audit_trail

  connectivity_mode  = var.connectivity_mode
  availability_zones = var.availability_zones
  ami_id             = var.ami_id
  db_engine_version  = var.db_engine_version
  certificate_arn    = var.certificate_arn
  rds_ca_bundle      = var.rds_ca_bundle
}
