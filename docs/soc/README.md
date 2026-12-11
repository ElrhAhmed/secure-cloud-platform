# AtlasDesk Cloud SOC

## Telemetry map

| Source | What to collect | Investigative limit |
|---|---|---|
| VPC Flow Logs | Interface, timestamp, endpoints, ports, byte counts, ACCEPT/REJECT | Packet metadata with aggregation and delivery delay. Some traffic is omitted by AWS. |
| ALB CloudWatch | Healthy/unhealthy hosts and ALB-generated 5xx | Health and impact. No client-level access logs in this profile. |
| EC2 and RDS CloudWatch | Basic EC2 CPU, RDS CPU and DB connections | Changes in load or saturation. |
| EC2 journal | HTTP route categories, node health and bootstrap service status | Host-local and lost with the instance unless preserved. |
| Git, plan and state versions | Configuration and state changes, approval and drift | Git attribution applies to repository activity. Cloud management API history is outside scope. |
| Controlled tests | S3 signed/unsigned/denied responses, diagnostic status | Evidence of observable behavior during a bounded test window. |

The six built-in metric alarms evaluate five-minute periods, requiring two consecutive breaching periods. Healthy hosts below one treats missing as breaching. Unhealthy hosts at one or more and ALB 5xx at five or more treat missing as non-breaching. EC2/RDS CPU at 80 percent treats missing as missing. Review in CloudWatch. No notification or remediation automation is configured.

## Detection use cases

| Use case | Signal and trigger | Triage and response |
|---|---|---|
| Unauthorized S3 access | AT-11 or AT-12 indicates unexpected success or confirmed deny | Validate identity-policy scope, bucket policy, ACL prevention and endpoint policy. Revert unauthorized grants through reviewed IaC. |
| Excess workload IAM | Policy review or Checkov identifies broad permissions | Identify the exact policy and workload role. Compare intended resource and action scope. Tighten policies and repeat allowed/denied tests. |
| Network rejects | REJECT tuple matches known exercise or suspected new traffic | Associate ENI and tier, review source/destination SG and route table, test permitted paths. |
| Insecure configuration | Static review flags public storage, open ingress, IMDSv1 or unencrypted storage | Validate reachability and scope from code and inventory. Fix module, review a plan, and recheck. Use synthetic offline examples for exercises. |
| Availability degradation | Unhealthy host, ALB 5xx, CPU alarm or failed health check | Correlate target reason, local journal and traffic timing. Restore service or rebuild target via reviewed Terraform. |
| Infrastructure drift | Reviewed full plan or refresh-only plan reports changes | Confirm account, owner and intent. Reconcile through IaC with approved changes or recover state if corrupted. |

## Triage and network investigation

1. Record the alarm or finding, incident ID, operator, UTC start and environment. Confirm it came from the intended AWS account and Region.
2. Preserve only pertinent evidence and open a timeline. Record the observed port, direction, ENI, private address and action. For a suspected flow rejection, match the ENI to a tier using a read-only inventory, compare intended routes and declared SG rules, and verify the path against the [acceptance procedure](../ACCEPTANCE_TESTS.md).
3. Scope affected targets, identities and data. Consider delivery delay and sparse metrics. Confirm root cause against a plan/configuration change or operator evidence. Where attribution is unavailable, record it as unknown.
4. Contain in scope using an operator-reviewed change. Revert misconfiguration through Terraform, recover affected components, then rerun the observation and relevant allowed/denied tests.
5. Record prevention, owner and follow-up. Use the [incident worksheet](../incidents/README.md) and [recovery playbook](../runbooks/README.md).

CloudTrail and GuardDuty are excluded. CloudWatch and Flow Logs report service and network behavior. They do not provide a management-plane event trail, principal history or managed threat detections in this project.
