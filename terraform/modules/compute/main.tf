locals {
  application_dir = "${path.module}/../../../application"

  # EC2 accepts at most 16 KiB of raw user data. The gzip payload is measured as base64,
  # where 16 KiB is 21,848 characters. The uncompressed script is already above the limit.
  user_data_base64_limit = 21848
  files = {
    server        = "server.py"
    page          = "page.html"
    diagnose      = "diagnose.py"
    tickets       = "tickets.py"
    http_unit     = "atlasdesk.service"
    tools_unit    = "atlasdesk-tools.service"
    tickets_unit  = "atlasdesk-tickets.service"
    tickets_timer = "atlasdesk-tickets.timer"
  }
  # Each file is compressed on its own, because gzip cannot shrink text once it is base64.
  user_data = { for key, subnet in var.subnet_ids : key => base64gzip(templatefile("${local.application_dir}/bootstrap.sh.tftpl", merge(
    { for name, path in local.files : name => base64gzip(file("${local.application_dir}/${path}")) },
    {
      rds_ca   = base64gzip(var.rds_ca_bundle)
      http_env = base64gzip("APP_PORT=${var.app_port}\nAPP_NODE=${key}\n")
      config   = base64gzip(jsonencode(var.app_config))
    }
  ))) }
}

resource "aws_instance" "app" {
  for_each = var.subnet_ids

  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = each.value
  associate_public_ip_address = false
  iam_instance_profile        = var.instance_profile
  vpc_security_group_ids      = [var.security_group_id]
  monitoring                  = true
  ebs_optimized               = true

  user_data_base64                     = local.user_data[each.key]
  user_data_replace_on_change          = true
  instance_initiated_shutdown_behavior = "stop"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_protocol_ipv6          = "disabled"
    instance_metadata_tags      = "disabled"
  }

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    encrypted             = true
    delete_on_termination = true
  }

  lifecycle {
    precondition {
      condition     = length(local.user_data[each.key]) <= local.user_data_base64_limit
      error_message = "Compressed user data exceeds the 16 KiB EC2 limit. Reduce the application payload or CA bundle."
    }
  }

  tags = { Name = "${var.name}-${each.key}", Tier = "application" }
  volume_tags = {
    Name      = "${var.name}-${each.key}-root"
    Project   = var.name
    ManagedBy = "Terraform"
  }
}
