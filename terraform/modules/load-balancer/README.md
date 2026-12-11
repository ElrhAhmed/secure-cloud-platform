# Load Balancer module

Creates an ALB with one registered target per application subnet and an optional HTTPS listener.

| Interface | Values |
|---|---|
| Inputs | Public subnet and SG IDs, app port, instance IDs and optional ACM certificate |
| Outputs | DNS name, target group ARN and CloudWatch metric dimensions |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
