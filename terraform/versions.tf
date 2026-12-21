terraform {
  required_version = ">= 1.10, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Bucket and region come from backend.s3.tfbackend, created from the example file.
  backend "s3" {
    key          = "atlasdesk/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
