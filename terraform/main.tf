data "aws_ssm_parameter" "al2023" {
  count = var.ami_id == null ? 1 : 0
  name  = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  app_port      = 8080
  force_destroy = !var.deletion_protection
  ami_id        = var.ami_id == null ? nonsensitive(data.aws_ssm_parameter.al2023[0].value) : var.ami_id
}

module "storage" {
  source = "./modules/storage"

  bucket_name   = "${var.name}-assets-${var.expected_account_id}-${var.region}"
  force_destroy = local.force_destroy
}

module "audit" {
  source = "./modules/audit"
  count  = var.enable_audit_trail ? 1 : 0

  name          = var.name
  account_id    = var.expected_account_id
  region        = var.region
  force_destroy = local.force_destroy
}

module "network" {
  source = "./modules/network"

  name                        = var.name
  region                      = var.region
  vpc_cidr                    = var.vpc_cidr
  availability_zones          = var.availability_zones
  connectivity_mode           = var.connectivity_mode
  endpoint_security_group_ids = module.security_groups.endpoint_ids
  sample_object_arn           = module.storage.sample_arn
  app_bucket_arn              = module.storage.bucket_arn
}

module "security_groups" {
  source = "./modules/security-groups"

  name              = var.name
  vpc_id            = module.network.vpc_id
  app_port          = local.app_port
  connectivity_mode = var.connectivity_mode
  s3_prefix_list_id = module.network.s3_prefix_list_id
  enable_https      = var.certificate_arn != null
}

module "database" {
  source = "./modules/database"

  name                  = var.name
  subnet_ids            = module.network.data_subnet_ids
  security_group_id     = module.security_groups.ids["database"]
  instance_class        = var.db_instance_class
  engine_version        = var.db_engine_version
  multi_az              = var.db_multi_az
  backup_retention_days = var.backup_retention_days
  deletion_protection   = var.deletion_protection
  log_retention_days    = var.log_retention_days
}

module "iam" {
  source = "./modules/iam"

  name                  = var.name
  account_id            = var.expected_account_id
  region                = var.region
  sample_arn            = module.storage.sample_arn
  diagnostic_secret_arn = module.database.master_secret_arn
  flow_log_group_arn    = module.monitoring.log_group_arn
}

module "compute" {
  source = "./modules/compute"

  name              = var.name
  subnet_ids        = module.network.app_subnet_ids
  security_group_id = module.security_groups.ids["app"]
  instance_profile  = module.iam.instance_profile
  instance_type     = var.instance_type
  ami_id            = local.ami_id
  app_port          = local.app_port
  rds_ca_bundle     = var.rds_ca_bundle
  app_config = {
    region                = var.region
    bucket                = module.storage.bucket
    key                   = module.storage.sample_key
    db_hostname           = module.database.hostname
    diagnostic_secret_arn = module.database.master_secret_arn
  }

  # Routes and security groups must exist before cloud-init runs on first boot.
  depends_on = [module.network, module.security_groups]
}

module "load_balancer" {
  source = "./modules/load-balancer"

  name                = var.name
  vpc_id              = module.network.vpc_id
  subnet_ids          = values(module.network.public_subnet_ids)
  security_group_id   = module.security_groups.ids["alb"]
  instance_ids        = module.compute.instance_ids
  app_port            = local.app_port
  certificate_arn     = var.certificate_arn
  deletion_protection = var.deletion_protection

  depends_on = [module.network]
}

module "monitoring" {
  source = "./modules/monitoring"

  name              = var.name
  retention_days    = var.log_retention_days
  vpc_id            = module.network.vpc_id
  flow_role_arn     = module.iam.flow_role_arn
  alb_arn_suffix    = module.load_balancer.arn_suffix
  target_arn_suffix = module.load_balancer.target_arn_suffix
  db_identifier     = module.database.identifier
  instance_ids      = module.compute.instance_ids
}
