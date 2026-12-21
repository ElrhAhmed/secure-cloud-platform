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
    db_log_groups    = module.database.log_group_names
    audit_trail      = one(module.audit[*].trail_name)
    audit_bucket     = one(module.audit[*].bucket)
  }
}

output "controls" {
  description = "Non-secret security settings for review and tests."
  value = {
    database_deletion_protection      = module.database.deletion_protection
    database_multi_az                 = module.database.multi_az
    load_balancer_deletion_protection = module.load_balancer.deletion_protection
    flow_log_covers_vpc               = module.monitoring.flow_log_vpc_id == module.network.vpc_id
    flow_log_traffic_type             = module.monitoring.flow_log_traffic_type
    audit_trail_enabled               = length(module.audit) == 1
    audit_trail_multi_region          = one(module.audit[*].multi_region)
    audit_log_file_validation         = one(module.audit[*].log_file_validation)
    unattached_security_groups = sort(setsubtract(values(module.security_groups.ids), concat(
      tolist(module.load_balancer.security_group_ids),
      module.compute.security_group_ids,
      tolist(module.database.security_group_ids),
      module.network.endpoint_security_group_ids,
    )))
  }
}
