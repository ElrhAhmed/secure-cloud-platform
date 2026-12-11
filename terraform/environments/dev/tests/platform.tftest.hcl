mock_provider "aws" {
  override_during = plan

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
}

variables {
  expected_account_id = "000000000000"
  ami_id              = "ami-00000000000000000"
  # Syntax placeholder for mocked plans. The test never uses it as a trust anchor.
  rds_ca_bundle = "-----BEGIN CERTIFICATE-----\nMOCK\n-----END CERTIFICATE-----"
}

run "endpoint_profile" {
  command = plan

  assert {
    condition = (
      output.inventory.vpc_cidr == "10.10.0.0/16" &&
      length(output.inventory.public_subnets) == 2 &&
      length(output.inventory.app_subnets) == 2 &&
      length(output.inventory.data_subnets) == 2 &&
      length(output.inventory.instances) == 2
    )
    error_message = "The platform needs its own CIDR, two subnets per tier and one instance per app subnet."
  }
}

run "nat_and_https_profile" {
  command = plan

  variables {
    connectivity_mode = "nat"
    certificate_arn   = "arn:aws:acm:eu-west-3:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = length(output.inventory.instances) == 2
    error_message = "Alternate connectivity and HTTPS must retain both private targets."
  }
}
