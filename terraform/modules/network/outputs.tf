output "vpc_id" {
  description = "Platform VPC ID."
  value       = aws_vpc.platform.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs keyed by tier and zone."
  value       = { for key, subnet in aws_subnet.tier : key => subnet.id if local.subnets[key].tier == "public" }
}

output "app_subnet_ids" {
  description = "Application subnet IDs keyed by tier and zone."
  value       = { for key, subnet in aws_subnet.tier : key => subnet.id if local.subnets[key].tier == "app" }
}

output "data_subnet_ids" {
  description = "Isolated database subnet IDs."
  value       = [for key, subnet in aws_subnet.tier : subnet.id if local.subnets[key].tier == "data"]
}

output "s3_prefix_list_id" {
  description = "Regional S3 prefix list exposed by the gateway endpoint."
  value       = aws_vpc_endpoint.s3.prefix_list_id
}

output "vpc_cidr" {
  description = "CIDR of the provisioned VPC."
  value       = aws_vpc.platform.cidr_block
}

output "endpoint_security_group_ids" {
  description = "Security groups attached to the interface endpoints."
  value       = distinct(flatten([for endpoint in aws_vpc_endpoint.service : tolist(endpoint.security_group_ids)]))
}

output "nat_gateway_ids" {
  description = "NAT gateway IDs keyed by app subnet. Empty in endpoints mode."
  value       = { for key, gateway in aws_nat_gateway.app : key => gateway.id }
}
