# Compute module

Runs the application and manages host startup with cloud-init and systemd.

| Interface | Values |
|---|---|
| Inputs | Private subnet map, runtime identity and SG, AMI strategy, CA bundle and diagnostic configuration |
| Outputs | Instance IDs by subnet key |

See the [architecture](../../../docs/architecture.md) and [acceptance tests](../../../docs/ACCEPTANCE_TESTS.md) for verification and context.
