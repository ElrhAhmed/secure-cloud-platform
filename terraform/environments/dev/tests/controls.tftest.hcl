mock_provider "aws" {
  override_during = plan

  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-3a", "eu-west-3b"] }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
}

run "isolated_subnets_and_service_routes" {
  command = plan

  module {
    source = "../../modules/network"
  }

  variables {
    name                        = "atlasdesk-dev"
    region                      = "eu-west-3"
    vpc_cidr                    = "10.10.0.0/16"
    availability_zones          = null
    connectivity_mode           = "endpoints"
    endpoint_security_group_ids = ["sg-0123456789abcdef0"]
    enable_secret_endpoint      = true
    sample_object_arn           = "arn:aws:s3:::atlasdesk-test/samples/welcome.txt"
    app_bucket_arn              = "arn:aws:s3:::atlasdesk-test"
  }

  assert {
    condition = tomap({ for key, subnet in aws_subnet.tier : key => subnet.cidr_block }) == tomap({
      public_a = "10.10.1.0/24", public_b = "10.10.2.0/24", app_a = "10.10.11.0/24"
      app_b    = "10.10.12.0/24", data_a = "10.10.21.0/24", data_b = "10.10.22.0/24"
    })
    error_message = "The six DEV subnet CIDRs must match the tier plan."
  }

  assert {
    condition = (
      aws_subnet.tier["app_a"].availability_zone != aws_subnet.tier["app_b"].availability_zone &&
      alltrue([for subnet in aws_subnet.tier : !subnet.map_public_ip_on_launch]) &&
      toset(keys(aws_route_table_association.tier)) == toset(keys(aws_subnet.tier)) &&
      toset(keys(aws_route.public)) == toset(["public_a", "public_b"]) &&
      alltrue([for route in aws_route.public : route.destination_cidr_block == "0.0.0.0/0"]) &&
      length(aws_route.app_nat) == 0 &&
      length(aws_nat_gateway.app) == 0
    )
    error_message = "Use distinct AZs, explicit tier routing, and Internet routes on public tables only."
  }

  assert {
    condition = (
      aws_vpc_endpoint.s3.vpc_endpoint_type == "Gateway" &&
      toset(keys(aws_vpc_endpoint.service)) == toset(["ssm", "ssmmessages", "secretsmanager"]) &&
      alltrue([for endpoint in aws_vpc_endpoint.service : endpoint.private_dns_enabled])
    )
    error_message = "DEV requires gateway S3 and private DNS for the three service endpoints."
  }
}

run "zonal_nat_gateways" {
  command = plan

  module {
    source = "../../modules/network"
  }

  variables {
    name                        = "atlasdesk-dev"
    region                      = "eu-west-3"
    vpc_cidr                    = "10.10.0.0/16"
    availability_zones          = ["eu-west-3a", "eu-west-3b"]
    connectivity_mode           = "nat"
    endpoint_security_group_ids = []
    enable_secret_endpoint      = true
    sample_object_arn           = "arn:aws:s3:::atlasdesk-test/samples/welcome.txt"
    app_bucket_arn              = "arn:aws:s3:::atlasdesk-test"
  }

  assert {
    condition = (
      toset(keys(aws_nat_gateway.app)) == toset(["app_a", "app_b"]) &&
      toset(keys(aws_eip.nat)) == toset(["app_a", "app_b"]) &&
      toset(keys(aws_route.app_nat)) == toset(["app_a", "app_b"]) &&
      length(aws_vpc_endpoint.service) == 0 &&
      aws_vpc_endpoint.s3.vpc_endpoint_type == "Gateway"
    )
    error_message = "NAT mode needs one gateway per zone, app routes only, and the S3 gateway."
  }
}

run "private_ec2" {
  command = plan

  module {
    source = "../../modules/compute"
  }

  variables {
    name              = "atlasdesk-dev"
    environment       = "dev"
    subnet_ids        = { app_a = "subnet-0123456789abcdef0", app_b = "subnet-0123456789abcdef1" }
    security_group_id = "sg-0123456789abcdef0"
    instance_profile  = "atlasdesk-test"
    instance_type     = "t3.micro"
    ami_id            = "ami-0123456789abcdef0"
    app_port          = 8080
    rds_ca_bundle     = "mock-ca"
    app_config = {
      region                = "eu-west-3"
      bucket                = "atlasdesk-test"
      key                   = "samples/welcome.txt"
      db_hostname           = "mock.example.invalid"
      diagnostic_secret_arn = null
    }
  }

  assert {
    condition = (
      toset(keys(aws_instance.app)) == toset(["app_a", "app_b"]) &&
      alltrue([for instance in aws_instance.app :
        !instance.associate_public_ip_address &&
        one(instance.metadata_options).http_tokens == "required" &&
        one(instance.root_block_device).encrypted &&
        instance.monitoring &&
        instance.ebs_optimized
      ])
    )
    error_message = "Both application hosts require private networking, IMDSv2 and encrypted EBS."
  }
}

run "oversized_user_data_rejected" {
  command = plan

  module {
    source = "../../modules/compute"
  }

  variables {
    name              = "atlasdesk-dev"
    environment       = "dev"
    subnet_ids        = { app_a = "subnet-0123456789abcdef0" }
    security_group_id = "sg-0123456789abcdef0"
    instance_profile  = "atlasdesk-test"
    instance_type     = "t3.micro"
    ami_id            = "ami-0123456789abcdef0"
    app_port          = 8080
    # About 64 KB of high-entropy text that gzip cannot bring under the 16 KiB limit.
    rds_ca_bundle = join("", [for index in range(1000) : sha256(tostring(index))])
    app_config = {
      region                = "eu-west-3"
      bucket                = "atlasdesk-test"
      key                   = "samples/welcome.txt"
      db_hostname           = "mock.example.invalid"
      diagnostic_secret_arn = null
    }
  }

  expect_failures = [aws_instance.app]
}

run "private_postgres" {
  command = plan

  module {
    source = "../../modules/database"
  }

  variables {
    name                  = "atlasdesk-dev"
    engine_version        = "16"
    instance_class        = "db.t4g.micro"
    subnet_ids            = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
    security_group_id     = "sg-0123456789abcdef0"
    multi_az              = false
    backup_retention_days = 1
    deletion_protection   = false
    disposable            = true
    log_retention_days    = 3
  }

  assert {
    condition = (
      !aws_db_instance.postgres.publicly_accessible &&
      aws_db_instance.postgres.storage_encrypted &&
      aws_db_instance.postgres.manage_master_user_password &&
      !aws_db_instance.postgres.multi_az &&
      aws_db_instance.postgres.skip_final_snapshot &&
      contains([for parameter in aws_db_parameter_group.postgres.parameter : "${parameter.name}=${parameter.value}"], "rds.force_ssl=1")
    )
    error_message = "DEV Postgres requires private encrypted storage, managed credentials, TLS and disposable lifecycle."
  }

  assert {
    condition = (
      aws_db_instance.postgres.iam_database_authentication_enabled &&
      toset(aws_db_instance.postgres.enabled_cloudwatch_logs_exports) == toset(["postgresql", "upgrade"]) &&
      toset([for group in aws_cloudwatch_log_group.exports : group.name]) == toset([
        "/aws/rds/instance/atlasdesk-dev/postgresql", "/aws/rds/instance/atlasdesk-dev/upgrade"
      ]) &&
      alltrue([for group in aws_cloudwatch_log_group.exports : group.retention_in_days == 3])
    )
    error_message = "PostgreSQL logs must export to Terraform-managed groups with bounded retention, and IAM authentication must be available."
  }
}

run "private_object_storage" {
  command = plan

  module {
    source = "../../modules/storage"
  }

  variables {
    bucket_name = "atlasdesk-test"
    disposable  = false
  }

  assert {
    condition = (
      !aws_s3_bucket.app.force_destroy &&
      aws_s3_bucket_public_access_block.app.block_public_acls &&
      aws_s3_bucket_public_access_block.app.ignore_public_acls &&
      aws_s3_bucket_public_access_block.app.block_public_policy &&
      aws_s3_bucket_public_access_block.app.restrict_public_buckets &&
      one(aws_s3_bucket_ownership_controls.app.rule).object_ownership == "BucketOwnerEnforced" &&
      one(one(aws_s3_bucket_server_side_encryption_configuration.app.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256" &&
      one(aws_s3_bucket_versioning.app.versioning_configuration).status == "Enabled" &&
      one(aws_s3_bucket_lifecycle_configuration.app.rule).status == "Enabled" &&
      one(one(aws_s3_bucket_lifecycle_configuration.app.rule).abort_incomplete_multipart_upload).days_after_initiation == 7
    )
    error_message = "Persistent S3 storage must be private, encrypted, ACL-free and protected from automatic purge."
  }
}

run "dev_workload_permissions" {
  command = plan

  module {
    source = "../../modules/iam"
  }

  variables {
    name                  = "atlasdesk-dev"
    region                = "eu-west-3"
    account_id            = "000000000000"
    sample_arn            = "arn:aws:s3:::atlasdesk-test/samples/welcome.txt"
    diagnostic_secret_arn = "arn:aws:secretsmanager:eu-west-3:000000000000:secret:mock-test-abc123"
    flow_log_group_arn    = "arn:aws:logs:eu-west-3:000000000000:log-group:/atlasdesk/dev/vpc"
  }

  assert {
    condition = (
      length(jsondecode(aws_iam_role_policy.workload.policy).Statement) == 2 &&
      alltrue([for statement in jsondecode(aws_iam_role_policy.workload.policy).Statement :
        statement.Effect == "Allow" && (
          (one(statement.Action) == "s3:GetObject" && one(statement.Resource) == var.sample_arn) ||
          (one(statement.Action) == "secretsmanager:GetSecretValue" &&
            one(statement.Resource) == var.diagnostic_secret_arn &&
          statement.Condition.StringEquals["secretsmanager:VersionStage"] == "AWSCURRENT")
        )
      ])
    )
    error_message = "DEV workload IAM needs exact object read and current secret read only."
  }
}

run "persistent_workload_permissions" {
  command = plan

  module {
    source = "../../modules/iam"
  }

  variables {
    name                  = "atlasdesk-prod"
    region                = "eu-west-3"
    account_id            = "000000000000"
    sample_arn            = "arn:aws:s3:::atlasdesk-test/samples/welcome.txt"
    diagnostic_secret_arn = null
    flow_log_group_arn    = "arn:aws:logs:eu-west-3:000000000000:log-group:/atlasdesk/prod/vpc"
  }

  assert {
    condition = (
      one(one(jsondecode(aws_iam_role_policy.workload.policy).Statement).Action) == "s3:GetObject" &&
      one(one(jsondecode(aws_iam_role_policy.workload.policy).Statement).Resource) == var.sample_arn
    )
    error_message = "Persistent workloads must have no DB master-secret grant."
  }
}

run "web_listener_and_targets" {
  command = plan

  module {
    source = "../../modules/load-balancer"
  }

  variables {
    name                = "atlasdesk-dev"
    vpc_id              = "vpc-0123456789abcdef0"
    subnet_ids          = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
    security_group_id   = "sg-0123456789abcdef0"
    instance_ids        = { app_a = "i-0123456789abcdef0", app_b = "i-0123456789abcdef1" }
    app_port            = 8080
    certificate_arn     = "arn:aws:acm:eu-west-3:000000000000:certificate/00000000-0000-0000-0000-000000000000"
    deletion_protection = false
  }

  assert {
    condition = (
      one(aws_lb_listener.http.default_action).type == "redirect" &&
      one(aws_lb_listener.https).protocol == "HTTPS" &&
      aws_lb_target_group.app.protocol == "HTTP" &&
      toset(keys(aws_lb_target_group_attachment.app)) == toset(keys(var.instance_ids))
    )
    error_message = "An existing certificate enables HTTPS and HTTP redirect while preserving both private targets."
  }
}

run "tier_security_groups" {
  command = plan

  module {
    source = "../../modules/security-groups"
  }

  variables {
    name              = "atlasdesk-dev"
    vpc_id            = "vpc-0123456789abcdef0"
    app_port          = 8080
    connectivity_mode = "endpoints"
    s3_prefix_list_id = "pl-0123456789abcdef0"
    enable_https      = false
  }

  assert {
    condition = (
      toset(keys(aws_vpc_security_group_ingress_rule.listener)) == toset(["80"]) &&
      toset(keys(aws_vpc_security_group_ingress_rule.tier)) == toset(["alb_app", "app_db", "app_endpoint"]) &&
      aws_vpc_security_group_ingress_rule.tier["app_db"].from_port == 5432 &&
      alltrue([for rule in aws_vpc_security_group_ingress_rule.tier : rule.cidr_ipv4 == null]) &&
      length(aws_vpc_security_group_egress_rule.nat_https) == 0 &&
      aws_vpc_security_group_egress_rule.s3.prefix_list_id == var.s3_prefix_list_id
    )
    error_message = "Only the ALB listener is public and tier ingress must reference peer security groups."
  }
}

run "protected_persistent_postgres" {
  command = plan

  module {
    source = "../../modules/database"
  }

  variables {
    name                  = "atlasdesk-prod"
    engine_version        = "16"
    instance_class        = "db.t4g.medium"
    subnet_ids            = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
    security_group_id     = "sg-0123456789abcdef0"
    multi_az              = true
    backup_retention_days = 14
    deletion_protection   = true
    disposable            = false
    log_retention_days    = 30
  }

  assert {
    condition = (
      !aws_db_instance.postgres.publicly_accessible &&
      aws_db_instance.postgres.storage_encrypted &&
      aws_db_instance.postgres.manage_master_user_password &&
      aws_db_instance.postgres.multi_az &&
      aws_db_instance.postgres.deletion_protection &&
      aws_db_instance.postgres.backup_retention_period == 14 &&
      !aws_db_instance.postgres.skip_final_snapshot &&
      aws_db_instance.postgres.final_snapshot_identifier == "atlasdesk-prod-final"
    )
    error_message = "The persistent Multi-AZ profile must retain deletion protection and backups."
  }
}

run "management_audit_trail" {
  command = plan

  module {
    source = "../../modules/audit"
  }

  variables {
    name       = "atlasdesk-dev"
    account_id = "000000000000"
    region     = "eu-west-3"
    disposable = true
  }

  assert {
    condition = (
      aws_cloudtrail.management.is_multi_region_trail &&
      aws_cloudtrail.management.include_global_service_events &&
      aws_cloudtrail.management.enable_log_file_validation &&
      aws_cloudtrail.management.enable_logging &&
      aws_cloudtrail.management.s3_bucket_name == "atlasdesk-dev-trail-000000000000-eu-west-3" &&
      one(aws_cloudtrail.management.event_selector).include_management_events &&
      one(aws_cloudtrail.management.event_selector).read_write_type == "All" &&
      length(one(aws_cloudtrail.management.event_selector).data_resource) == 0 &&
      length(aws_cloudtrail.management.insight_selector) == 0
    )
    error_message = "One multi-Region management-events trail with log file validation and no paid data events or Insights."
  }

  assert {
    condition = (
      aws_s3_bucket.trail.force_destroy &&
      aws_s3_bucket_public_access_block.trail.block_public_acls &&
      aws_s3_bucket_public_access_block.trail.ignore_public_acls &&
      aws_s3_bucket_public_access_block.trail.block_public_policy &&
      aws_s3_bucket_public_access_block.trail.restrict_public_buckets &&
      one(aws_s3_bucket_ownership_controls.trail.rule).object_ownership == "BucketOwnerEnforced" &&
      one(one(aws_s3_bucket_server_side_encryption_configuration.trail.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256" &&
      one(aws_s3_bucket_versioning.trail.versioning_configuration).status == "Enabled" &&
      one(aws_s3_bucket_lifecycle_configuration.trail.rule).status == "Enabled"
    )
    error_message = "The CloudTrail bucket must be private, ACL-free, encrypted, versioned and lifecycle-managed."
  }

  assert {
    condition = (
      length(jsondecode(aws_s3_bucket_policy.trail.policy).Statement) == 3 &&
      anytrue([for statement in jsondecode(aws_s3_bucket_policy.trail.policy).Statement :
        statement.Effect == "Deny" && statement.Action == "s3:*" &&
        statement.Condition.Bool["aws:SecureTransport"] == "false"
      ]) &&
      alltrue([for statement in jsondecode(aws_s3_bucket_policy.trail.policy).Statement :
        statement.Effect == "Deny" || (
          statement.Principal == { Service = "cloudtrail.amazonaws.com" } &&
          statement.Condition.StringEquals["aws:SourceArn"] == "arn:aws:cloudtrail:eu-west-3:000000000000:trail/atlasdesk-dev"
        )
      ]) &&
      anytrue([for statement in jsondecode(aws_s3_bucket_policy.trail.policy).Statement :
        statement.Action == "s3:PutObject" &&
        statement.Resource == "arn:aws:s3:::atlasdesk-dev-trail-000000000000-eu-west-3/AWSLogs/000000000000/*" &&
        statement.Condition.StringEquals["s3:x-amz-acl"] == "bucket-owner-full-control"
      ])
    )
    error_message = "Only CloudTrail, for this trail, may write log files, and only under the account prefix over TLS."
  }
}
