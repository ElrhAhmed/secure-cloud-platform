# Security Groups module

Uses standalone IPv4 and referenced SG rules. Database and endpoint response traffic uses stateful return paths.

| Interface | Values |
|---|---|
| Inputs | VPC ID, app port, S3 prefix list and listener/connectivity settings |
| Outputs | Tier security group IDs |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
