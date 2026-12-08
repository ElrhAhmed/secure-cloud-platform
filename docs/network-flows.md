# Network flows (target, not yet deployed)

| Source | Destination | Protocol | Purpose |
|---|---|---|---|
| Internet | Public ALB | HTTPS 443 | Application entry |
| ALB | Private app SG | Application port TBD | Forward requests |
| App SG | Private DB SG | DB port TBD | Data access |
| App SG | Regional S3 prefix list | HTTPS 443 | Private artifact access |

Separate route tables for public, app and data. No direct internet ingress to app or database. Administrative access method TBD; no broad SSH. Validate exact ports and deny cases during implementation.
