# Iam module

EC2 and Flow Logs use separate trust policies and action scopes.

| Interface | Values |
|---|---|
| Inputs | Exact object and optional secret ARNs, account, region and log-group ARN |
| Outputs | Ready-to-use instance profile and delivery role ARN |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
