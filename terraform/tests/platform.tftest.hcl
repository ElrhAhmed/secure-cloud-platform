mock_provider "aws" {
  override_during = plan

  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-3a", "eu-west-3b"] }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }

  mock_resource "aws_s3_bucket" {
    defaults = { arn = "arn:aws:s3:::mock-atlasdesk-test" }
  }

  mock_resource "aws_db_instance" {
    defaults = {
      address = "mock-db.example.invalid"
      master_user_secret = [{
        secret_arn    = "arn:aws:secretsmanager:eu-west-3:000000000000:secret:mock-test-abc123"
        secret_status = "active"
        kms_key_id    = "mock-key"
      }]
    }
  }
}

# Fills computed values at apply time only, for the mocked apply run below.
mock_provider "aws" {
  alias = "applied"

  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-3a", "eu-west-3b"] }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_resource "aws_s3_bucket" {
    defaults = { arn = "arn:aws:s3:::mock-atlasdesk-test" }
  }

  mock_resource "aws_db_instance" {
    defaults = {
      address = "mock-db.example.invalid"
      master_user_secret = [{
        secret_arn    = "arn:aws:secretsmanager:eu-west-3:000000000000:secret:mock-test-abc123"
        secret_status = "active"
        kms_key_id    = "mock-key"
      }]
    }
  }

  mock_resource "aws_lb" {
    defaults = {
      arn        = "arn:aws:elasticloadbalancing:eu-west-3:000000000000:loadbalancer/app/mock/0000000000000000"
      arn_suffix = "app/mock/0000000000000000"
    }
  }

  mock_resource "aws_lb_target_group" {
    defaults = {
      arn        = "arn:aws:elasticloadbalancing:eu-west-3:000000000000:targetgroup/mock/0000000000000000"
      arn_suffix = "targetgroup/mock/0000000000000000"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = { arn = "arn:aws:logs:eu-west-3:000000000000:log-group:mock:*" }
  }

  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::000000000000:role/mock" }
  }
}

variables {
  expected_account_id = "000000000000"
  ami_id              = "ami-00000000000000000"
  # Syntax placeholder for mocked plans. The test never uses it as a trust anchor.
  rds_ca_bundle = "-----BEGIN CERTIFICATE-----\nMOCK\n-----END CERTIFICATE-----"
}

run "default_profile" {
  command = plan

  assert {
    condition = (
      output.inventory.vpc_cidr == "10.10.0.0/16" &&
      length(output.inventory.public_subnets) == 2 &&
      length(output.inventory.app_subnets) == 2 &&
      length(output.inventory.data_subnets) == 2 &&
      length(output.inventory.instances) == 2
    )
    error_message = "The platform needs two subnets per tier and one instance per app subnet."
  }

  assert {
    condition = (
      length(module.network.nat_gateway_ids) == 2 &&
      !output.controls.database_deletion_protection &&
      !output.controls.load_balancer_deletion_protection &&
      !output.controls.database_multi_az
    )
    error_message = "Defaults are NAT mode with one gateway per AZ, no deletion protection and Single-AZ RDS."
  }

  assert {
    condition = (
      output.controls.audit_trail_enabled &&
      output.controls.audit_trail_multi_region &&
      output.controls.audit_log_file_validation
    )
    error_message = "The platform creates a multi-Region management-events trail with log file validation."
  }
}

run "public_ami_parameter" {
  command = plan

  variables {
    ami_id = null
  }

  assert {
    condition     = length(output.inventory.instances) == 2
    error_message = "Without a pinned AMI the platform resolves the AL2023 public parameter for both hosts."
  }
}

run "endpoints_and_https_profile" {
  command = plan

  variables {
    connectivity_mode = "endpoints"
    certificate_arn   = "arn:aws:acm:eu-west-3:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = length(module.network.nat_gateway_ids) == 0 && length(output.inventory.instances) == 2
    error_message = "Endpoints mode removes the NAT gateways and keeps both private targets."
  }
}

run "protected_profile" {
  command = plan

  variables {
    deletion_protection = true
    db_multi_az         = true
  }

  assert {
    condition = (
      output.controls.database_deletion_protection &&
      output.controls.load_balancer_deletion_protection &&
      output.controls.database_multi_az
    )
    error_message = "Deletion protection and Multi-AZ must reach the database and the ALB."
  }
}

# Resource IDs are unknown in a mocked plan. A mocked apply creates no infrastructure and
# resolves them, so the cross-module wiring behind two Checkov false positives can be checked.
run "control_wiring" {
  command = apply

  providers = {
    aws = aws.applied
  }

  assert {
    condition = (
      output.controls.flow_log_covers_vpc &&
      output.controls.flow_log_traffic_type == "ALL" &&
      length(output.controls.unattached_security_groups) == 0
    )
    error_message = "The VPC needs an ALL-traffic Flow Log and every tier security group must be attached."
  }
}
