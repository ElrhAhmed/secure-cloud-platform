# Threat model

The boundaries are Internet-to-edge, edge-to-app, app-to-data, workload-to-managed services and operator-to-management. Only a synthetic fixture and public demo response are within scope.

| Exposure | Preventive control | Evidence or response |
|---|---|---|
| Direct host/database ingress | Private IPv4, isolated database route tables and referenced SGs | Verify target/subnet inventory and database rules. Correlate Flow Logs for rejected traffic. |
| Unauthorized S3 access | Public access block, disabled ACLs, exact IAM object permission and scoped gateway policy | Test signed retrieval, denied list and unsigned request. Review any broader grant. |
| Workload credential misuse | Temporary instance credentials, IMDSv2 and web-process metadata restrictions | Review IAM and verify current-secret access stays limited to DEV. Persistent data requires a dedicated SQL identity. |
| Wrong state or drift | Account guards, versioned state keys, lockfiles and reviewed plans | Reconcile state and observed inventory before operational changes. |
| Node or database outage | Two ALB targets, health routing and RDS backups | Inspect target health, alarms, journal and restoration markers. Single-AZ DEV DB remains a dependency. |

Management API auditing and managed threat detection are outside scope. See [SOC procedures](soc/README.md) for triage and evidence rules.
