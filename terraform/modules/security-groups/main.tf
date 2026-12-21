locals {
  tiers = var.connectivity_mode == "endpoints" ? toset(["alb", "app", "database", "endpoint"]) : toset(["alb", "app", "database"])
}

resource "aws_security_group" "tier" {
  for_each = local.tiers

  # checkov:skip=CKV2_AWS_5:False positive. The groups are attached to the ALB, EC2, RDS and endpoints in other modules, as the platform tests assert.
  name        = "${var.name}-${each.key}"
  description = "AtlasDesk ${each.key} tier"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-${each.key}" }
}

resource "aws_vpc_security_group_ingress_rule" "listener" {
  for_each = var.enable_https ? toset(["80", "443"]) : toset(["80"])

  security_group_id = aws_security_group.tier["alb"].id
  description       = "Public ALB listener"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.value)
  to_port           = tonumber(each.value)
}

locals {
  tier_links = merge({
    alb_app = { source = "alb", target = "app", port = var.app_port }
    app_db  = { source = "app", target = "database", port = 5432 }
    }, var.connectivity_mode == "endpoints" ? {
    app_endpoint = { source = "app", target = "endpoint", port = 443 }
  } : {})
}

resource "aws_vpc_security_group_ingress_rule" "tier" {
  for_each = local.tier_links

  security_group_id            = aws_security_group.tier[each.value.target].id
  referenced_security_group_id = aws_security_group.tier[each.value.source].id
  description                  = "${each.value.source} to ${each.value.target}"
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "tier" {
  for_each = local.tier_links

  security_group_id            = aws_security_group.tier[each.value.source].id
  referenced_security_group_id = aws_security_group.tier[each.value.target].id
  description                  = "${each.value.source} to ${each.value.target}"
  ip_protocol                  = "tcp"
  from_port                    = each.value.port
  to_port                      = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "s3" {
  security_group_id = aws_security_group.tier["app"].id
  description       = "Regional Amazon S3 over HTTPS"
  prefix_list_id    = var.s3_prefix_list_id
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "nat_https" {
  count = var.connectivity_mode == "nat" ? 1 : 0

  security_group_id = aws_security_group.tier["app"].id
  description       = "Outbound HTTPS through the NAT gateways"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
