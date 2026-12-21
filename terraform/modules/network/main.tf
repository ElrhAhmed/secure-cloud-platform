data "aws_availability_zones" "usable" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required", "opted-in"]
  }

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

data "aws_partition" "current" {}

locals {
  zones = var.availability_zones == null ? slice(sort(data.aws_availability_zones.usable.names), 0, 2) : var.availability_zones
  subnets = {
    public_a = { tier = "public", zone = 0, netnum = 1 }
    public_b = { tier = "public", zone = 1, netnum = 2 }
    app_a    = { tier = "app", zone = 0, netnum = 11 }
    app_b    = { tier = "app", zone = 1, netnum = 12 }
    data_a   = { tier = "data", zone = 0, netnum = 21 }
    data_b   = { tier = "data", zone = 1, netnum = 22 }
  }
  app_subnets = { for key, subnet in local.subnets : key => subnet if subnet.tier == "app" }
  services    = concat(["ssm", "ssmmessages"], var.enable_secret_endpoint ? ["secretsmanager"] : [])
}

resource "aws_vpc" "platform" {
  # checkov:skip=CKV2_AWS_11:False positive. The Flow Log is declared in the monitoring module and asserted by the platform tests.
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = var.name }
}

resource "aws_default_security_group" "closed" {
  vpc_id = aws_vpc.platform.id
  tags   = { Name = "${var.name}-default-closed" }
}

resource "aws_subnet" "tier" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.platform.id
  availability_zone       = local.zones[each.value.zone]
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, each.value.netnum)
  map_public_ip_on_launch = false
  tags                    = { Name = "${var.name}-${each.key}", Tier = each.value.tier }

  lifecycle {
    precondition {
      condition     = contains(data.aws_availability_zones.usable.names, local.zones[each.value.zone])
      error_message = "Select Availability Zones currently available to the platform account."
    }
  }
}

resource "aws_internet_gateway" "public" {
  vpc_id = aws_vpc.platform.id
  tags   = { Name = var.name }
}

resource "aws_route_table" "tier" {
  for_each = local.subnets

  vpc_id = aws_vpc.platform.id
  tags   = { Name = "${var.name}-${each.key}" }
}

resource "aws_route_table_association" "tier" {
  for_each = local.subnets

  subnet_id      = aws_subnet.tier[each.key].id
  route_table_id = aws_route_table.tier[each.key].id
}

resource "aws_route" "public" {
  for_each = { for key, subnet in local.subnets : key => subnet if subnet.tier == "public" }

  route_table_id         = aws_route_table.tier[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.public.id
}

# NAT mode: one gateway per Availability Zone. Each app subnet routes through the gateway
# in its own zone, so losing one zone does not cut outbound access for the other.
resource "aws_eip" "nat" {
  for_each = var.connectivity_mode == "nat" ? local.app_subnets : {}

  domain = "vpc"
  tags   = { Name = "${var.name}-nat-${trimprefix(each.key, "app_")}" }
}

resource "aws_nat_gateway" "app" {
  for_each = var.connectivity_mode == "nat" ? local.app_subnets : {}

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.tier["public_${trimprefix(each.key, "app_")}"].id
  tags          = { Name = "${var.name}-${trimprefix(each.key, "app_")}" }

  depends_on = [aws_internet_gateway.public]
}

resource "aws_route" "app_nat" {
  for_each = var.connectivity_mode == "nat" ? local.app_subnets : {}

  route_table_id         = aws_route_table.tier[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.app[each.key].id
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.platform.id
  vpc_endpoint_type = "Gateway"
  service_name      = "com.amazonaws.${var.region}.s3"
  route_table_ids   = [for key in keys(local.app_subnets) : aws_route_table.tier[key].id]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AtlasDeskArtifactsAndAmazonLinuxRepositories"
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource = [
        var.sample_object_arn,
        "arn:${data.aws_partition.current.partition}:s3:::al2023-repos-${var.region}-de612dc2/*"
      ]
      }, {
      Sid       = "AllowListAuthorizationCheck"
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:ListBucket"
      Resource  = var.app_bucket_arn
    }]
  })
  tags = { Name = "${var.name}-s3" }
}

resource "aws_vpc_endpoint" "service" {
  for_each = var.connectivity_mode == "endpoints" ? toset(local.services) : toset([])

  vpc_id              = aws_vpc.platform.id
  vpc_endpoint_type   = "Interface"
  service_name        = "com.amazonaws.${var.region}.${each.key}"
  subnet_ids          = [for key in keys(local.app_subnets) : aws_subnet.tier[key].id]
  private_dns_enabled = true
  security_group_ids  = var.endpoint_security_group_ids
  tags                = { Name = "${var.name}-${each.key}" }
}
