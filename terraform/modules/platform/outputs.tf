output "inventory" {
  description = "Resource identifiers for operator verification. No secret values."
  value = {
    vpc_id           = module.network.vpc_id
    vpc_cidr         = module.network.vpc_cidr
    public_subnets   = module.network.public_subnet_ids
    app_subnets      = module.network.app_subnet_ids
    data_subnets     = module.network.data_subnet_ids
    instances        = module.compute.instance_ids
    alb_dns          = module.load_balancer.dns_name
    target_group_arn = module.load_balancer.target_group_arn
    db_identifier    = module.database.identifier
    db_hostname      = module.database.hostname
    app_bucket       = module.storage.bucket
    sample_key       = module.storage.sample_key
    flow_log_group   = module.monitoring.log_group_name
    flow_log_id      = module.monitoring.flow_log_id
  }
}
