resource "aws_cloudwatch_log_group" "flow" {
  # checkov:skip=CKV_AWS_158:AWS-owned CloudWatch Logs encryption; a KMS CMK adds cost outside the lab budget.
  name              = "/atlasdesk/${var.environment}/vpc"
  retention_in_days = var.retention_days
}

resource "aws_flow_log" "vpc" {
  vpc_id                   = var.vpc_id
  traffic_type             = "ALL"
  max_aggregation_interval = 600
  log_destination_type     = "cloud-watch-logs"
  log_destination          = aws_cloudwatch_log_group.flow.arn
  iam_role_arn             = var.flow_role_arn
}

locals {
  alb_dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_arn_suffix
  }
  alarms = {
    healthy-targets = {
      namespace   = "AWS/ApplicationELB", metric = "HealthyHostCount"
      dimensions  = local.alb_dimensions, statistic = "Minimum"
      threshold   = 1, comparison = "LessThanThreshold", missing = "breaching"
      description = "No healthy AtlasDesk targets"
    }
    unhealthy-targets = {
      namespace   = "AWS/ApplicationELB", metric = "UnHealthyHostCount"
      dimensions  = local.alb_dimensions, statistic = "Maximum"
      threshold   = 1, comparison = "GreaterThanOrEqualToThreshold", missing = "notBreaching"
      description = "One or more AtlasDesk targets failed health checks"
    }
    alb-5xx = {
      namespace   = "AWS/ApplicationELB", metric = "HTTPCode_ELB_5XX_Count"
      dimensions  = { LoadBalancer = var.alb_arn_suffix }, statistic = "Sum"
      threshold   = 5, comparison = "GreaterThanOrEqualToThreshold", missing = "notBreaching"
      description = "At least five ALB-generated HTTP 5xx responses in a period"
    }
    rds-cpu = {
      namespace   = "AWS/RDS", metric = "CPUUtilization"
      dimensions  = { DBInstanceIdentifier = var.db_identifier }, statistic = "Average"
      threshold   = 80, comparison = "GreaterThanOrEqualToThreshold", missing = "missing"
      description = "RDS average CPU at or above 80 percent"
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "service" {
  for_each = local.alarms

  alarm_name          = "${var.name}-${each.key}"
  alarm_description   = each.value.description
  namespace           = each.value.namespace
  metric_name         = each.value.metric
  dimensions          = each.value.dimensions
  statistic           = each.value.statistic
  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  period              = 300
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  treat_missing_data  = each.value.missing
}

resource "aws_cloudwatch_metric_alarm" "instance_cpu" {
  for_each = var.instance_ids

  alarm_name          = "${var.name}-${each.key}-cpu"
  alarm_description   = "EC2 average CPU at or above 80 percent"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  dimensions          = { InstanceId = each.value }
  statistic           = "Average"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 80
  period              = 300
  evaluation_periods  = 2
  treat_missing_data  = "missing"
}
