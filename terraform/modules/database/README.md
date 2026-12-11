# Database module

Uses PostgreSQL 16 with TLS required, gp3 encryption and RDS-managed credentials.

| Interface | Values |
|---|---|
| Inputs | Data subnet IDs, DB SG, instance class, engine version and lifecycle inputs |
| Outputs | RDS name, hostname and managed secret ARN |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
