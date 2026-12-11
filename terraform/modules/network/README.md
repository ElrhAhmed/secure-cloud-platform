# Network module

Creates six route tables and their associations. Creates SSM and SSM Messages endpoints plus a Secrets Manager endpoint in DEV, or one NAT gateway. The S3 route is installed in the application tables.

| Interface | Values |
|---|---|
| Inputs | CIDR and AZ pair, connectivity mode and endpoint policy inputs |
| Outputs | VPC, tier subnet IDs and regional S3 prefix list |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
