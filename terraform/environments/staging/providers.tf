provider "aws" {
  region              = "eu-west-3"
  allowed_account_ids = [var.expected_account_id]

  default_tags {
    tags = {
      Project     = "AtlasDesk"
      Environment = "staging"
      ManagedBy   = "Terraform"
    }
  }
}
